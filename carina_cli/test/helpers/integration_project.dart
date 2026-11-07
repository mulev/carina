import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/devices/emulator.dart';
import 'package:carina_cli/src/devices/simulator.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/dependency_resolution.dart';
import 'package:carina_cli/src/testing/integration_phases.dart';
import 'package:carina_cli/src/testing/integration_suite.dart';
import 'package:carina_cli/src/testing/integration_targets.dart';
import 'package:path/path.dart' as p;

import 'recording_process_starter.dart';
import 'sample_app.dart';
import 'testing_project.dart';

/// One target a case drives the suite over.
IntegrationTarget integrationTarget(
  String platform,
  String id, {
  bool virtual = false,
  bool running = true,
}) => (
  platform: platform,
  deviceId: id,
  label: '${platform == 'android' ? 'Android' : 'iOS'} — $id',
  isVirtual: virtual,
  isRunning: running,
);

/// This invocation's run directory under [app].
RunLog integrationRunLog(TargetApp app) =>
    RunLog.create(appRoot: app.root, kind: 'integration');

/// One `IntegrationSuite` run, with every collaborator faked.
Future<SuiteVerdict> runIntegration(
  RecordingProcessStarter host, {
  required TargetApp app,
  required List<IntegrationTarget> targets,
  RunLog? log,
  List<SuiteVerdict> skips = const [],
  String? file,
  bool parallel = false,
  bool clean = false,
  RecordingStdout? terminal,
}) => IntegrationSuite(
  appRoot: app.root,
  config: configOf(app),
  starter: host.call,
  log: log ?? integrationRunLog(app),
  targets: targets,
  dependencies: DependencyResolution(starter: host.call),
  simulators: SimulatorControl(starter: host.call),
  emulators: EmulatorControl(starter: host.call),
  skips: skips,
  file: file,
  parallel: parallel,
  clean: clean,
  terminal: terminal ?? RecordingStdout(),
).run();

/// One row the fake `flutter devices --machine` serves.
typedef StubDevice = ({String id, String name, String platform, bool virtual});

/// A device row for [integrationHost] to report.
StubDevice stubDevice(
  String id, {
  required String platform,
  String? name,
  bool virtual = false,
}) => (id: id, name: name ?? id, platform: platform, virtual: virtual);

/// The Android id the fixture app carries.
///
/// Deliberately not its `bundle_id`: one string for both is what hides an
/// `application_id`/`bundle_id` mix-up, and `carina/example/carina.yaml:10-11`
/// carries two that differ.
const fixtureApplicationId = 'dev.madbunnies.fablum_app';

/// A temp app with a `tests:` block, two different app ids, and the files
/// `carina test integration` checks for before it runs.
///
/// [driver] writes `integration_test_driver.dart` at the app root, which a
/// `device_only` entry needs; [files] are created under the app root as the
/// `--file` check expects to find them.
TargetApp integrationApp({
  String deviceOnly = '[]',
  bool driver = true,
  List<String> files = const [],
}) {
  final app = appWithTests(
    tests:
        'tests:\n'
        '  flavor: fixtures\n'
        '  integration_entrypoint: integration_test/all_tests.dart\n'
        '  device_only: $deviceOnly',
  );
  editFile(
    app.carinaYaml,
    'application_id: dev.madbunnies.fablum',
    'application_id: $fixtureApplicationId',
  );
  if (driver) {
    File(p.join(app.root, integrationDriver))
      ..createSync(recursive: true)
      ..writeAsStringSync('void main() {}\n');
  }
  for (final file in files) {
    File(p.join(app.root, file))
      ..createSync(recursive: true)
      ..writeAsStringSync('void main() {}\n');
  }
  return app;
}

/// A host answering every tool the integration suite runs, spawning nothing.
///
/// [devices] is what `flutter devices --machine` reports; [simulators] maps a
/// udid to the state `xcrun simctl list devices` reports for it, and
/// [bootFails] holds the udids whose `bootstatus` refuses. [failing] names the
/// device ids a `flutter test`/`drive` invocation exits 1 for, which is how a
/// case fails one platform without touching the other. [enforced] is
/// `flutter pub get --enforce-lockfile`'s exit code, and [spy] sees every call
/// on its way past.
RecordingProcessStarter integrationHost({
  List<StubDevice> devices = const [],
  Map<String, String> simulators = const {},
  Set<String> bootFails = const {},
  Set<String> failing = const {},
  int enforced = 0,
  void Function(RecordedStart call)? spy,
}) => RecordingProcessStarter((call) {
  spy?.call(call);
  if (call.executable == 'git' || call.executable == 'adb') {
    return scriptedProcess();
  }
  if (call.executable == 'xcrun') {
    if (call.arguments[1] == 'list') {
      return scriptedProcess(
        stdout: [
          jsonEncode({
            'devices': {
              'iOS-18-0': [
                for (final entry in simulators.entries)
                  {'udid': entry.key, 'state': entry.value},
              ],
            },
          }),
        ],
      );
    }
    if (call.arguments[1] == 'bootstatus') {
      return scriptedProcess(
        exitCode: bootFails.contains(call.arguments[2]) ? 1 : 0,
      );
    }
    return scriptedProcess();
  }
  if (call.arguments.first == 'devices') {
    return scriptedProcess(
      stdout: [
        jsonEncode([
          for (final device in devices)
            {
              'id': device.id,
              'name': device.name,
              'targetPlatform': device.platform,
              'emulator': device.virtual,
            },
        ]),
      ],
    );
  }
  if (call.arguments.first == 'pub') {
    return scriptedProcess(exitCode: enforced);
  }
  return scriptedProcess(
    stdout: const ['All tests passed!'],
    exitCode: failing.contains(deviceOf(call.arguments)) ? 1 : 0,
  );
});

/// The `-d <id>` value of a flutter invocation, or null when it has none.
String? deviceOf(List<String> arguments) {
  final flag = arguments.indexOf('-d');
  return flag == -1 ? null : arguments[flag + 1];
}

/// Every call [host] took, as the tool it ran and what it ran it for.
List<String> stepsOf(RecordingProcessStarter host) => [
  for (final call in host.calls)
    switch (p.basename(call.executable)) {
      'adb' => 'adb pm clear',
      'xcrun' => 'xcrun ${call.arguments[1]}',
      final tool => '$tool ${call.arguments.first}',
    },
];
