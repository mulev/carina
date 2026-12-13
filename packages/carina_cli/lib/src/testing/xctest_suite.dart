import 'package:path/path.dart' as p;

import '../devices/device.dart';
import '../devices/device_picker.dart';
import '../devices/device_scan.dart';
import '../devices/simulator.dart';
import '../doctor/target_app.dart';
import '../new/flutter_toolchain.dart';
import '../proc/process_host.dart';
import '../proc/suite_runner.dart';
import '../proc/suite_verdict.dart';
import '../proc/tool_paths.dart';

/// One simulator, with how this run found it.
typedef _ResolvedSimulator = ({String udid, bool wasPreBooted});

/// The booted iOS simulators in [devices]. Virtual only: `-destination id=`
/// addresses a simulator udid, so a connected iPhone is never a candidate.
List<Device> _bootedSimulators(List<Device> devices) => [
  for (final device in devices)
    if (device.isVirtual && deviceFamily(device.targetPlatform) == 'ios')
      device,
];

/// The booted simulator XCTest should run on, asked for when several are up
/// and a human is at the terminal — the same rule the integration suite
/// follows.
///
/// The native suite calls this before either branch starts, so a prompt
/// never lands minutes into the run or in the middle of Gradle's output.
/// Null hands the decision back to [runXcTestSuite]: no simulator is booted
/// (it boots one itself) or the device list could not be read (it reports
/// that as a failure with the remedy).
///
/// [ask] replaces the terminal read in tests.
Future<String?> pickBootedSimulator({
  required TargetApp app,
  required ProcessStarter starter,
  required bool interactive,
  String? Function(String question)? ask,
}) async {
  try {
    final devices = await DeviceScan(
      starter: starter,
    ).attached(appRoot: app.root);
    return pickDevice(
      _bootedSimulators(devices),
      interactive: interactive,
      ask: ask,
    )?.id;
  } on ToolchainFailure {
    return null;
  }
}

/// Runs the app's XCTest target on a simulator.
///
/// [hostIsMacOS] is a parameter rather than a read of `Platform.isMacOS`
/// because the non-macOS branch is one of the failure sites this suite has to
/// prove, and a static is not something a test can set.
///
/// [tag] prefixes the live view when this branch shares a terminal with the
/// Android one under `--parallel`.
Future<SuiteVerdict> runXcTestSuite({
  required TargetApp app,
  required SuiteRunner runner,
  required ProcessStarter starter,
  required bool hostIsMacOS,
  String? requestedDevice,
  String? iosClass,
  String? tag,
}) async {
  const label = 'iOS — RunnerTests';
  if (!hostIsMacOS) {
    // Not a chosen skip: the caller asked for iOS tests on a host that cannot
    // run them (`run_native_unit_tests.sh:386-391`).
    return SuiteVerdict.notRun(
      label,
      'iOS tests require macOS. Pass --skip-ios to run without them.',
    );
  }
  // Probed separately from the simulator scan so the message names the real
  // cause: without it, a machine with no command-line tools reports "no
  // simulator" and sends the reader to Xcode's device manager
  // (`run_native_unit_tests.sh:392-394`).
  if ((await capture(starter, 'xcrun', ['--find', 'simctl'])).exitCode != 0) {
    return SuiteVerdict.notRun(
      label,
      "xcrun not found. Install Xcode's command-line tools, or pass "
      '--skip-ios.',
    );
  }

  final _ResolvedSimulator? simulator;
  try {
    simulator = await _resolveSimulator(
      app: app,
      starter: starter,
      requested: requestedDevice,
    );
  } on ToolchainFailure catch (error) {
    // An unreadable device list is an environment failure like any other:
    // `DeviceScan` refuses to report it as "no devices", and this suite
    // refuses to report it as a pass.
    return SuiteVerdict.notRun(label, '$error Or pass --skip-ios.');
  }
  if (simulator == null) {
    return SuiteVerdict.notRun(
      label,
      'no simulator available. Create one in Xcode and boot it, or pass '
      '--skip-ios.',
    );
  }

  try {
    return await _buildThenTest(
      app: app,
      runner: runner,
      udid: simulator.udid,
      iosClass: iosClass,
      tag: tag,
    );
  } finally {
    await _restoreSimulator(starter: starter, simulator: simulator);
  }
}

/// Builds the app for the simulator at [udid], then runs XCTest against it.
///
/// The order is mandatory, and so is doing both at `Debug`. XCTest runs
/// whatever bundle the derived data holds, so without a fresh simulator build
/// it silently tests a stale one whenever test files or dependencies changed —
/// the measurement `run_native_unit_tests.sh:42-46,397-399` records.
///
/// Flavor-free on purpose. `Runner` and the plain `Debug` configuration
/// survive an app's prod/fixtures split, XCTest exercises Swift host code
/// rather than Flutter assets, and this build must use the same configuration
/// as the `xcodebuild test` below or XCTest tests a bundle built differently
/// (`run_native_unit_tests.sh:400-407`).
Future<SuiteVerdict> _buildThenTest({
  required TargetApp app,
  required SuiteRunner runner,
  required String udid,
  String? iosClass,
  String? tag,
}) async {
  final built = await runner.run(
    label: 'iOS — flutter build ios --simulator --debug',
    logName: 'ios_build',
    executable: toolPath('flutter', app.root),
    arguments: ['build', 'ios', '--simulator', '--debug'],
    workingDirectory: p.absolute(app.root),
    tag: tag,
  );
  if (built.isFailure) {
    // Carried, not rebuilt. A timeout arrives here as `notRun` with the
    // remedy in its reason, its duration and its log file; relabelling it
    // `failed` threw all three away and the summary then printed an empty
    // path, because it prints `logFile?.path ?? reason` and a `failed`
    // verdict has no reason. Same mistake phase 16 deleted twice.
    if (built.isSkipped) return built;
    return SuiteVerdict.failed(
      'iOS — build failed, XCTest not run',
      exitCode: built.exitCode,
      duration: built.duration,
      logFile: built.logFile,
    );
  }

  // `--ios-class` narrows the target to one class, which is how a developer
  // iterating on one XCTest file avoids paying for the whole target.
  final onlyTesting = iosClass == null
      ? 'RunnerTests'
      : 'RunnerTests/$iosClass';
  return runner.run(
    label: 'iOS — xcodebuild test ($onlyTesting)',
    logName: 'ios_test',
    executable: 'xcodebuild',
    arguments: [
      'test',
      '-workspace',
      'Runner.xcworkspace',
      '-scheme',
      'Runner',
      '-configuration',
      'Debug',
      '-destination',
      'id=$udid',
      '-only-testing:$onlyTesting',
    ],
    workingDirectory: p.absolute(app.platformDir('ios')),
    tag: tag,
  );
}

/// The simulator to test on, booted and ready, or null when there is none.
///
/// Virtual only, and not a preference overridden: `-destination id=`
/// addresses a simulator udid, so a connected iPhone is not a candidate for
/// this suite at all.
///
/// An explicit `--ios-device` is taken unchecked, as fablum takes it at
/// `run_native_unit_tests.sh:272-275` — the caller named it. Its running
/// state still comes from the scan, because that is what decides which arm of
/// the restore runs; a udid the scan does not list is not running, since a
/// booted simulator always appears there.
Future<_ResolvedSimulator?> _resolveSimulator({
  required TargetApp app,
  required ProcessStarter starter,
  String? requested,
}) async {
  final simulators = _bootedSimulators(
    await DeviceScan(starter: starter).attached(appRoot: app.root),
  );

  final String udid;
  final bool wasPreBooted;
  if (requested != null) {
    udid = requested;
    wasPreBooted = simulators.any(
      (device) => device.id == requested && device.isRunning,
    );
  } else {
    // Never asks: a human's choice among several booted simulators is made
    // up front by [pickBootedSimulator], which the native suite runs before
    // either branch and passes in as [requested]. Reaching here without one
    // means none was booted, or the caller drives this branch alone, and
    // either way the first candidate is taken.
    final chosen = pickDevice(simulators, interactive: false);
    if (chosen == null) {
      // The scan only ever lists *booted* simulators, so an empty list here
      // means "none running", not "none exists". Ask simctl directly for the
      // stopped-virtual tier the epic promises, and boot the first one.
      final offered = await SimulatorControl(starter: starter).available();
      if (offered.isEmpty) return null;
      udid = offered.first.udid;
      wasPreBooted = false;
    } else {
      udid = chosen.id;
      wasPreBooted = chosen.isRunning;
    }
  }

  // Booting a simulator is the runner's job (`_shared/validators.md`, "Device
  // and simulator policy"); a boot that fails is still a failure, and the
  // caller turns this null into `SuiteVerdict.notRun`.
  if (!wasPreBooted &&
      !await SimulatorControl(starter: starter).ensureBooted(udid)) {
    return null;
  }
  return (udid: udid, wasPreBooted: wasPreBooted);
}

/// Puts the simulator back the way the run found it.
///
/// Two arms, both measured. A simulator this run booted is shut down, so an
/// unattended run leaves no simulator window behind. A simulator that was
/// already up is re-booted when it is no longer running, because `xcodebuild`
/// tears down its test destination and can shut down a simulator it did not
/// boot — taking a developer's working simulator with it
/// (`run_native_unit_tests.sh:118-132`).
///
/// Best effort throughout: cleanup must never turn a passing run into a
/// failing one, the same rule `shots/shot_status_bar.dart` follows for its
/// status-bar restore. A fresh [SimulatorControl] on purpose — its boot
/// snapshot has to be read after `xcodebuild`, not before.
Future<void> _restoreSimulator({
  required ProcessStarter starter,
  required _ResolvedSimulator simulator,
}) async {
  final control = SimulatorControl(starter: starter);
  if (!simulator.wasPreBooted) {
    await control.shutdown(simulator.udid);
    return;
  }
  await control.ensureBooted(simulator.udid);
}
