import 'dart:io';

import 'package:path/path.dart' as p;

import '../devices/emulator.dart';
import '../devices/simulator.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../proc/suite_runner.dart';
import '../proc/suite_verdict.dart';
import '../proc/tool_paths.dart';
import '../schema/carina_yaml.dart';
import 'app_state_reset.dart';
import 'dependency_resolution.dart';
import 'integration_phases.dart';
import 'integration_targets.dart';
import 'parallel_dispatch.dart';

/// The label this suite reports under, in logs and in the summary table.
const integrationSuiteLabel = 'Integration tests';

/// Runs the resolved targets and reports one verdict for the run.
///
/// One target at a time within a platform; the platforms themselves either
/// run in Android→iOS order or, under `--parallel`, one branch each. Every
/// collaborator is injected, so a whole run is driven on a host with no
/// device, no Xcode and no Android SDK.
class IntegrationSuite {
  /// Holds one invocation's answers.
  ///
  /// [simulators] is the same [SimulatorControl] the device scan read its boot
  /// states from: a second instance would take a second snapshot and could
  /// disagree with the targets this run was built from.
  IntegrationSuite({
    required this._appRoot,
    required this._config,
    required this._starter,
    required this._log,
    required this._targets,
    required this._dependencies,
    required this._simulators,
    required this._emulators,
    List<SuiteVerdict> skips = const [],
    this._file,
    this._clean = false,
    this._parallel = false,
    this._verbose = false,
    this._stopped = _neverStopped,
    IOSink? terminal,
  }) : _skips = [...skips],
       _terminal = terminal ?? stdout;

  final String _appRoot;
  final CarinaYaml _config;
  final ProcessStarter _starter;
  final RunLog _log;
  final List<IntegrationTarget> _targets;
  final DependencyResolution _dependencies;
  final SimulatorControl _simulators;
  final EmulatorControl _emulators;
  final bool Function() _stopped;
  final List<SuiteVerdict> _skips;
  final String? _file;
  final bool _clean;
  final bool _parallel;
  final bool _verbose;
  final IOSink _terminal;

  /// Runs every target this invocation resolved.
  Future<SuiteVerdict> run() async {
    final started = DateTime.now();
    if (_clean) _cleanFailures();

    // Resolved once, here, ahead of the dispatch rather than inside it: two
    // concurrent `flutter pub get` runs in one directory race on
    // `.dart_tool/package_config.json`, and a call moved inside the branch
    // would leave the sequential path resolving once while the parallel path
    // resolved twice (`selftest_integration_runner.sh` assertion 5).
    final aborted = await _dependencies.resolveOnce(appRoot: _appRoot);
    if (aborted != null) {
      _say(aborted.message);
      _say('Dependency resolution failed — no suite was run.');
      return _finish(
        mergeVerdicts(integrationSuiteLabel, [
          aborted,
        ], duration: DateTime.now().difference(started)),
      );
    }

    final ready = await _readyTargets();
    final platforms = [
      for (final platform in const ['android', 'ios'])
        if (ready.any((target) => target.platform == platform)) platform,
    ];

    final parts = <SuiteVerdict>[];
    if (_parallel && platforms.length > 1) {
      parts.addAll(
        await dispatchBranches([
          for (final platform in platforms)
            (
              platform: platform,
              run: (RunLog branch) =>
                  _runPlatform(platform, ready, branch, '[$platform] '),
            ),
        ], _log),
      );
    } else {
      for (final platform in platforms) {
        parts.addAll(await _runPlatform(platform, ready, _log, null));
      }
    }

    // The skips last, so the merged reason reads in the order the run
    // reported them. `SuiteVerdict` renders its own line and carries its own
    // policy: a skip the caller asked for leaves the exit code alone, one the
    // environment forced does not.
    for (final skip in _skips) {
      _say(skip.message);
    }
    return _finish(
      mergeVerdicts(integrationSuiteLabel, [
        ...parts,
        ..._skips,
      ], duration: DateTime.now().difference(started)),
    );
  }

  /// Readies every virtual target before any build starts.
  ///
  /// Ordered ahead of the builds because booting after one is the bug itself —
  /// measured 2026-11-04, a 519-second Xcode build followed by CoreSimulator
  /// code 405, "Unable to lookup in current state: Shutdown"
  /// (`run_integration_tests.sh:600-608`). A target the scan already found
  /// running is left alone, so nothing is cold-booted twice.
  Future<List<IntegrationTarget>> _readyTargets() async {
    final ready = <IntegrationTarget>[];
    for (final target in _targets) {
      if (await _ensureReady(target)) {
        ready.add(target);
        continue;
      }
      final android = target.platform == 'android';
      _skips.add(
        SuiteVerdict.notRun(
          android ? 'Android' : 'iOS',
          '${target.deviceId} would not start. '
          '${android ? androidSkipFix : iosSkipFix}',
        ),
      );
    }
    return ready;
  }

  Future<bool> _ensureReady(IntegrationTarget target) async {
    if (!target.isVirtual || target.isRunning) return true;
    _say('  ${target.label} is not running — starting it.');
    return target.platform == 'ios'
        ? _simulators.ensureBooted(target.deviceId)
        : _emulators.ensureRunning(target.deviceId);
  }

  /// Runs one platform's targets, one after another, into [log].
  Future<List<SuiteVerdict>> _runPlatform(
    String platform,
    List<IntegrationTarget> ready,
    RunLog log,
    String? tag,
  ) async {
    final verdicts = <SuiteVerdict>[];
    for (final target in ready) {
      if (target.platform != platform) continue;
      // An interrupt kills the child it was holding, but nothing cancels this
      // loop: without the check it moved straight to the next device and
      // built there, on a host that is no longer watching for signals.
      if (_stopped()) {
        verdicts.add(SuiteVerdict.skipped(target.label, 'interrupted'));
        continue;
      }
      verdicts.addAll(await _runTarget(target, log, tag));
    }
    return verdicts;
  }

  /// Runs one target end to end and returns every verdict it produced.
  ///
  /// The order is fixed and is the point of the method: state reset precedes
  /// the build, so the build installs into a clean container, and
  /// `cleanupAppState` follows the last phase, so the next session finds the
  /// space it needs.
  Future<List<SuiteVerdict>> _runTarget(
    IntegrationTarget target,
    RunLog log,
    String? tag,
  ) async {
    final appId = target.platform == 'android'
        ? _config.app.applicationId
        : _config.app.bundleId;
    await resetAppState(
      platform: target.platform,
      deviceId: target.deviceId,
      appId: appId,
      isVirtual: target.isVirtual,
      starter: _starter,
      log: log.summary,
    );

    final runner = SuiteRunner(
      starter: _starter,
      log: log,
      terminal: _terminal,
    );
    final verdicts = _file == null
        ? await _runPhases(target, runner, log, tag)
        : await _runOneFile(target, runner, tag);

    await cleanupAppState(
      platform: target.platform,
      deviceId: target.deviceId,
      appId: appId,
      starter: _starter,
    );
    return verdicts;
  }

  /// The whole entrypoint, then one `flutter drive` per `device_only` entry.
  Future<List<SuiteVerdict>> _runPhases(
    IntegrationTarget target,
    SuiteRunner runner,
    RunLog log,
    String? tag,
  ) async {
    final tests = _config.tests;
    log.summary.writeln('${target.label} — Phase 1: flutter test');
    final verdicts = [
      await runner.run(
        label: '${target.label} — ${tests.integrationEntrypoint}',
        logName: '${_prefix(target)}_phase1',
        executable: _flutter,
        arguments: phaseOneArgs(
          entrypoint: tests.integrationEntrypoint,
          deviceId: target.deviceId,
          flavor: tests.flavor,
          verbose: _verbose,
        ),
        workingDirectory: _appRoot,
        noise: _noise,
        tag: tag,
      ),
    ];
    if (tests.deviceOnly.isEmpty) return verdicts;

    log.summary.writeln(
      '${target.label} — Phase 2: flutter drive (device-only)',
    );
    for (final file in tests.deviceOnly) {
      // Every file's verdict is kept rather than folded into a flag: the
      // short-circuit `selftest_integration_runner.sh` assertions 3 and 8
      // forbid is now impossible to write, because the loop has nothing to
      // short-circuit on.
      verdicts.add(await _drive(target, runner, file, tag));
    }
    return verdicts;
  }

  /// `--file` mode: the one file the caller named, on this target.
  ///
  /// A file that is also a `device_only` entry is driven, because that is what
  /// it needs to run at all; everything else goes through `flutter test`.
  Future<List<SuiteVerdict>> _runOneFile(
    IntegrationTarget target,
    SuiteRunner runner,
    String? tag,
  ) async {
    final file = _file!;
    final tests = _config.tests;
    if (tests.deviceOnly.contains(file)) {
      return [await _drive(target, runner, file, tag)];
    }
    return [
      await runner.run(
        label: '${target.label} — $file',
        logName: '${_prefix(target)}_${p.basenameWithoutExtension(file)}',
        executable: _flutter,
        arguments: singleFileArgs(
          target: file,
          deviceId: target.deviceId,
          flavor: tests.flavor,
          verbose: _verbose,
        ),
        workingDirectory: _appRoot,
        noise: _noise,
        tag: tag,
      ),
    ];
  }

  Future<SuiteVerdict> _drive(
    IntegrationTarget target,
    SuiteRunner runner,
    String file,
    String? tag,
  ) => runner.run(
    label: '${target.label} — $file (flutter drive)',
    logName: '${_prefix(target)}_${p.basenameWithoutExtension(file)}',
    executable: _flutter,
    arguments: phaseTwoArgs(
      target: file,
      deviceId: target.deviceId,
      flavor: _config.tests.flavor,
    ),
    workingDirectory: _appRoot,
    noise: _noise,
    tag: tag,
  );

  /// `--clean`: the artifact directories a previous run left behind
  /// (`run_integration_tests.sh:186-191`).
  void _cleanFailures() {
    for (final directory in [
      Directory(p.join(_appRoot, 'integration_test', 'failures')),
      Directory(p.join(_appRoot, 'test', 'failures')),
    ]) {
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    }
  }

  /// Prints this run's closing lines and hands [verdict] back.
  Future<SuiteVerdict> _finish(SuiteVerdict verdict) async {
    // Three states, not two, and they come from the two independent reads
    // rather than from one. A run where every platform was skipped fails
    // nothing and still proved nothing, so "all passed" is not the complement
    // of "something failed" (`carina-jri`).
    _say(switch (verdict) {
      final v when v.isSkipped && !v.isFailure =>
        'No suite ran — ${v.reason}. This run proved nothing.',
      final v when v.isFailure => 'One or more suites failed or did not run.',
      _ => 'All requested suites ran and passed.',
    });
    if (verdict.isFailure && !_verbose) {
      _say('Re-run with --verbose to see full flutter output inline.');
    }
    _say('Logs: ${_log.directory.path}/');
    await _log.summary.flush();
    return verdict;
  }

  /// One line to the live view and to this run's summary — the bash `log()`.
  void _say(String line) {
    _terminal.writeln(line);
    _log.summary.writeln(line);
  }

  /// Resolved once: every target of every branch runs the same binary, and
  /// the lookup stats the filesystem.
  late final String _flutter = toolPath('flutter', _appRoot);

  late final RegExp? _noise = _verbose ? null : _config.tests.noise;

  /// `android_<device>` / `ios_<device>` — the per-device log prefix.
  ///
  /// Fablum could use a bare platform name because it ran one device per
  /// platform. A matrix cannot: two Android devices would write the same
  /// `android_phase1.log` and the second would erase the first's evidence.
  String _prefix(IntegrationTarget target) =>
      '${target.platform}_'
      '${target.deviceId.replaceAll(RegExp('[^A-Za-z0-9]'), '_')}';
}

bool _neverStopped() => false;
