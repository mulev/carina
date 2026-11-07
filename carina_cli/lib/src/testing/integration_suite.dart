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

/// How one `carina test integration` invocation ended.
enum IntegrationOutcome {
  /// Every requested suite ran and passed.
  passed,

  /// A suite failed, or one that was asked for did not run.
  failed;

  /// What the process exits with.
  int get exitCode => this == passed ? 0 : 1;
}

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
  final List<SuiteVerdict> _skips;
  final String? _file;
  final bool _clean;
  final bool _parallel;
  final bool _verbose;
  final IOSink _terminal;

  /// Runs every target this invocation resolved.
  Future<IntegrationOutcome> run() async {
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
      return _finish(IntegrationOutcome.failed);
    }

    final ready = await _readyTargets();
    final platforms = [
      for (final platform in const ['android', 'ios'])
        if (ready.any((target) => target.platform == platform)) platform,
    ];

    var passed = true;
    if (_parallel && platforms.length > 1) {
      passed = await dispatchBranches([
        for (final platform in platforms)
          (
            platform: platform,
            run: (RunLog branch) =>
                _runPlatform(platform, ready, branch, '[$platform] '),
          ),
      ], _log);
    } else {
      for (final platform in platforms) {
        // Assigned first, then folded in: `passed && await …` would stop
        // running platforms after the first failure.
        final outcome = await _runPlatform(platform, ready, _log, null);
        passed = passed && outcome;
      }
    }

    // No local skip reporter: `SuiteVerdict` renders its own line and
    // `isFailure` is the policy — a skip the caller asked for leaves the exit
    // code alone, one the environment forced does not.
    for (final skip in _skips) {
      _say(skip.message);
      if (skip.isFailure) passed = false;
    }
    return _finish(
      passed ? IntegrationOutcome.passed : IntegrationOutcome.failed,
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
  Future<bool> _runPlatform(
    String platform,
    List<IntegrationTarget> ready,
    RunLog log,
    String? tag,
  ) async {
    var passed = true;
    for (final target in ready) {
      if (target.platform != platform) continue;
      final outcome = await _runTarget(target, log, tag);
      passed = passed && outcome;
    }
    return passed;
  }

  /// Runs one target end to end and returns whether it passed.
  ///
  /// The order is fixed and is the point of the method: state reset precedes
  /// the build, so the build installs into a clean container, and
  /// `cleanupAppState` follows the last phase, so the next session finds the
  /// space it needs.
  Future<bool> _runTarget(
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
    final passed = _file == null
        ? await _runPhases(target, runner, log, tag)
        : await _runOneFile(target, runner, tag);

    await cleanupAppState(
      platform: target.platform,
      deviceId: target.deviceId,
      appId: appId,
      starter: _starter,
    );
    return passed;
  }

  /// The whole entrypoint, then one `flutter drive` per `device_only` entry.
  Future<bool> _runPhases(
    IntegrationTarget target,
    SuiteRunner runner,
    RunLog log,
    String? tag,
  ) async {
    final tests = _config.tests;
    log.summary.writeln('${target.label} — Phase 1: flutter test');
    var passed = !(await runner.run(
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
    )).isFailure;
    if (tests.deviceOnly.isEmpty) return passed;

    log.summary.writeln(
      '${target.label} — Phase 2: flutter drive (device-only)',
    );
    for (final file in tests.deviceOnly) {
      // Assigned first, then folded in: `passed && await …` would stop running
      // device-only files after the first failure, which is the short-circuit
      // `selftest_integration_runner.sh` assertions 3 and 8 exist to forbid.
      final verdict = await _drive(target, runner, file, tag);
      passed = passed && !verdict.isFailure;
    }
    return passed;
  }

  /// `--file` mode: the one file the caller named, on this target.
  ///
  /// A file that is also a `device_only` entry is driven, because that is what
  /// it needs to run at all; everything else goes through `flutter test`.
  Future<bool> _runOneFile(
    IntegrationTarget target,
    SuiteRunner runner,
    String? tag,
  ) async {
    final file = _file!;
    final tests = _config.tests;
    if (tests.deviceOnly.contains(file)) {
      return !(await _drive(target, runner, file, tag)).isFailure;
    }
    final verdict = await runner.run(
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
    );
    return !verdict.isFailure;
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

  Future<IntegrationOutcome> _finish(IntegrationOutcome outcome) async {
    _say(
      outcome == IntegrationOutcome.passed
          ? 'All requested suites ran and passed.'
          : 'One or more suites failed or did not run.',
    );
    if (outcome == IntegrationOutcome.failed && !_verbose) {
      _say('Re-run with --verbose to see full flutter output inline.');
    }
    _say('Logs: ${_log.directory.path}/');
    await _log.summary.flush();
    return outcome;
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
