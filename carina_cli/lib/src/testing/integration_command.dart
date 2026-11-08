import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../devices/device.dart';
import '../devices/device_picker.dart';
import '../devices/device_scan.dart';
import '../devices/emulator.dart';
import '../devices/simulator.dart';
import '../doctor/target_app.dart';
import '../new/flutter_toolchain.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../proc/suite_verdict.dart';
import '../schema/carina_yaml.dart';
import '../schema/tests_config.dart';
import 'dependency_resolution.dart';
import 'integration_phases.dart';
import 'integration_suite.dart';
import 'integration_targets.dart';

/// Runs the device-bound integration suite over every device this invocation
/// resolved.
///
/// ```sh
/// carina test integration --all-devices --parallel --root ../fablum
/// ```
///
/// Exit codes: `0` when every requested suite ran and passed; `1` when one
/// failed, a declared platform had no device, a simulator would not boot, or
/// dependency resolution refused; `2` for an invocation this command cannot
/// act on at all.
class IntegrationCommand extends Command<int> {
  /// Registers the option surface. [starter] is injectable so a suite can
  /// drive the whole command with no device and no Xcode, and [interrupts]
  /// replaces the real signal source so a suite can raise one.
  IntegrationCommand({this._starter, this._interrupts}) {
    argParser
      ..addMultiOption(
        'device',
        help: 'Run on this device id. Repeatable; wins over auto-selection.',
      )
      ..addFlag(
        'all-devices',
        negatable: false,
        help:
            'Run on every attached non-desktop device of a declared platform.',
      )
      ..addOption('android-device', help: 'Android device or emulator id.')
      ..addOption('ios-device', help: 'iOS device or simulator id.')
      ..addFlag(
        'skip-android',
        negatable: false,
        help: 'Skip Android. A skip you asked for: exit 0.',
      )
      ..addFlag(
        'skip-ios',
        negatable: false,
        help: 'Skip iOS. A skip you asked for: exit 0.',
      )
      ..addOption(
        'file',
        help: 'Run only this file, on every platform that is not skipped.',
      )
      ..addFlag(
        'clean',
        negatable: false,
        help: 'Delete test artifact directories first.',
      )
      ..addFlag(
        'parallel',
        negatable: false,
        help: 'Run the Android and iOS branches concurrently.',
      )
      ..addFlag(
        'verbose',
        abbr: 'v',
        negatable: false,
        help: 'Stream full flutter output instead of the filtered view.',
      );
  }

  final ProcessStarter? _starter;
  final Stream<ProcessSignal>? _interrupts;

  @override
  String get name => 'integration';

  @override
  String get description =>
      'Run the device-bound integration suite on every resolved device.';

  @override
  String get invocation =>
      'carina test integration [--device <id>] [--all-devices] '
      '[--android-device <id>] [--ios-device <id>] [--skip-android] '
      '[--skip-ios] [--file <path>] [--clean] [--parallel] [--verbose]';

  @override
  Future<int> run() async {
    final app = TargetApp.at(globalResults!['root']! as String);
    final source = File(app.carinaYaml);
    if (!source.existsSync()) {
      print('no carina.yaml at ${app.root}; nothing to test');
      return 2;
    }
    final CarinaYaml config;
    try {
      config = CarinaYaml.parse(
        source.readAsStringSync(),
        path: app.carinaYaml,
      );
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    final problem = _usageProblem(app, config.tests);
    if (problem != null) {
      print('  ✗ $problem');
      return 2;
    }
    // Nothing above this line spawns, so nothing above it needs a host.
    return withProcessHost(
      starter: _starter,
      interrupts: _interrupts,
      (start, host) =>
          _runSuite(app, config, start, stopped: () => host.stopped),
    );
  }

  /// What makes this invocation impossible to act on, or null.
  ///
  /// Each of these is the caller's to fix before anything is spawned, which is
  /// why they are exit 2 and not a verdict: an unreadable flag surface is not
  /// a suite that failed.
  String? _usageProblem(TargetApp app, CarinaTestsConfig tests) {
    if (argResults!.multiOption('device').isNotEmpty &&
        argResults!.flag('all-devices')) {
      return '--device names the devices to run and --all-devices takes '
          'every one; pass one or the other.';
    }
    if (argResults!.flag('skip-android') && argResults!.flag('skip-ios')) {
      // Here and not in `runIntegrationSuite`, which `carina test all` also
      // calls: there the same pair is a legitimate invocation that runs the
      // unit suite and reports two skips.
      return 'skipping both platforms leaves this command nothing to run. '
          'Drop one, or drop the invocation — a row that checks nothing must '
          'not exit 0.';
    }
    if (tests.deviceOnly.isNotEmpty &&
        !File(p.join(app.root, integrationDriver)).existsSync()) {
      return 'tests.device_only needs a $integrationDriver at ${app.root} — '
          'add it, or drop the device_only entries.';
    }
    final file = _resolveFile(tests);
    if (file != null && !File(p.join(app.root, file)).existsSync()) {
      return 'no test file at ${p.join(app.root, file)}.';
    }
    return null;
  }

  /// The `--file` value as a path relative to the app root.
  ///
  /// A value carrying a separator is taken as given; a bare filename joins the
  /// entrypoint's own directory, which is what makes
  /// `--file help_sheet_test.dart` work the way fablum's does
  /// (`selftest_integration_runner.sh` assertion 4).
  String? _resolveFile(CarinaTestsConfig tests) {
    final value = argResults!.option('file');
    if (value == null) return null;
    return value.contains(p.separator)
        ? value
        : p.join(p.dirname(tests.integrationEntrypoint), value);
  }

  Future<int> _runSuite(
    TargetApp app,
    CarinaYaml config,
    ProcessStarter starter, {
    bool Function() stopped = _neverStopped,
  }) async {
    final verdict = await runIntegrationSuite(
      app: app,
      config: config,
      starter: starter,
      // One run log per invocation, so both branches and the summary share a
      // run directory.
      log: RunLog.create(appRoot: app.root, kind: 'integration'),
      dependencies: DependencyResolution(starter: starter),
      pinned: argResults!.multiOption('device'),
      androidDevice: argResults!.option('android-device'),
      iosDevice: argResults!.option('ios-device'),
      allDevices: argResults!.flag('all-devices'),
      skipAndroid: argResults!.flag('skip-android'),
      skipIos: argResults!.flag('skip-ios'),
      file: _resolveFile(config.tests),
      clean: argResults!.flag('clean'),
      parallel: argResults!.flag('parallel'),
      verbose: argResults!.flag('verbose'),
      stopped: stopped,
    );
    return verdict.isFailure ? 1 : 0;
  }
}

/// Resolves this invocation's device matrix and runs the suite over it.
///
/// Separate from the command because `carina test all` dispatches the same
/// suite with the same device resolution: a second copy there would be the
/// one place a device rule could drift between the two entry points. The
/// caller owns [log] and [dependencies], which is what lets one `carina test
/// all` invocation share a run directory and a single resolution with the
/// other suites.
Future<SuiteVerdict> runIntegrationSuite({
  required TargetApp app,
  required CarinaYaml config,
  required ProcessStarter starter,
  required RunLog log,
  required DependencyResolution dependencies,
  List<String> pinned = const [],
  String? androidDevice,
  String? iosDevice,
  bool allDevices = false,
  bool skipAndroid = false,
  bool skipIos = false,
  String? file,
  bool clean = false,
  bool parallel = false,
  bool verbose = false,
  bool Function() stopped = _neverStopped,
  EmulatorControl? avds,
}) async {
  // One snapshot of the simulators' boot states, shared with the scan that
  // classified the devices: a second instance would read simctl again and
  // could disagree with the targets this run was built from.
  final simulators = SimulatorControl(starter: starter);
  final emulators = avds ?? EmulatorControl(starter: starter);

  // A named AVD is started *before* the scan, because the scan lists
  // attached devices and a stopped AVD is not one. Without this the
  // stopped-virtual tier was unreachable on Android, `ensureRunning` had no
  // production caller at all, and `--android-device Pixel_8` answered "not
  // attached" about a device carina knows how to start. The serial it comes
  // up on is not knowable in advance, which is what `serialFor` is for.
  var pinnedDevices = pinned;
  if (androidDevice != null &&
      !skipAndroid &&
      (await emulators.avdNames()).contains(androidDevice)) {
    if (!await emulators.ensureRunning(androidDevice)) {
      return SuiteVerdict.notRun(
        integrationSuiteLabel,
        'the AVD $androidDevice did not finish booting',
      );
    }
    final serial = emulators.serialFor(androidDevice);
    if (serial != null) pinnedDevices = [...pinned, serial];
  }
  final List<Device> attached;
  try {
    attached = await DeviceScan(
      starter: starter,
      simulators: simulators,
    ).attached(appRoot: app.root);
  } on ToolchainFailure catch (error) {
    // An unreadable device list is an environment failure, never an empty
    // one: reporting "no devices" here would turn it into a silent skip.
    print('  ✗ $error');
    return SuiteVerdict.notRun(integrationSuiteLabel, '$error');
  }

  final resolved = resolveIntegrationTargets(
    declared: config.platforms.intersection(const {'android', 'ios'}),
    attached: attached,
    interactive: hasTty(),
    pinned: pinnedDevices,
    androidDevice: androidDevice,
    iosDevice: iosDevice,
    allDevices: allDevices,
    skipAndroid: skipAndroid,
    skipIos: skipIos,
  );
  return IntegrationSuite(
    appRoot: app.root,
    config: config,
    starter: starter,
    log: log,
    targets: resolved.targets,
    dependencies: dependencies,
    simulators: simulators,
    emulators: emulators,
    skips: resolved.skips,
    file: file,
    clean: clean,
    parallel: parallel,
    verbose: verbose,
    stopped: stopped,
  ).run();
}

bool _neverStopped() => false;
