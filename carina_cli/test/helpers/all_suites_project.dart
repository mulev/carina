import 'dart:convert';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:path/path.dart' as p;

import 'integration_project.dart';
import 'native_project.dart';
import 'recording_process_starter.dart';
import 'testing_project.dart';

/// A temp app all three suites can run against.
///
/// The union of what each one needs: a `tests:` block with an integration
/// entrypoint, the driver and entrypoint files on disk, a resolved
/// `.dart_tool`, and an `android/gradlew` for the native branch.
TargetApp allSuitesApp() => withGradleWrapper(
  integrationApp(files: const ['integration_test/all_tests.dart']),
);

/// The physical Android phone every full-run case attaches.
const fixturePhone = 'PHONE1';

/// The Android emulator a case attaches when it needs a second Android id.
const fixtureEmulator = 'emulator-5554';

/// The booted iOS simulator every full-run case attaches.
const fixtureSimulator = 'B1C2D3E4-0000-0000-0000-000000000001';

/// [allSuitesHost] over the standard matrix: one physical Android phone and
/// one booted simulator, so both platforms the fixture app declares have
/// somewhere to run. [devices] replaces that matrix outright.
RecordingProcessStarter fullHost({
  List<StubDevice> devices = const [],
  int gradle = 0,
  int xcodebuild = 0,
  int unit = 0,
  int enforced = 0,
  bool noJdk = false,
  Set<String> failing = const {},
}) => allSuitesHost(
  devices: devices.isEmpty
      ? [
          stubDevice(fixturePhone, platform: 'android-arm64', name: 'Pixel 8'),
          stubDevice(fixtureSimulator, platform: 'ios', virtual: true),
        ]
      : devices,
  simulators: const {fixtureSimulator: 'Booted'},
  gradle: gradle,
  xcodebuild: xcodebuild,
  unit: unit,
  enforced: enforced,
  noJdk: noJdk,
  failing: failing,
);

/// `carina test all <flags> --root <app>`, with [host] standing in for every
/// child process.
Future<({int code, String out})> runAll(
  List<String> flags,
  RecordingProcessStarter host,
  TargetApp app,
) => runCarinaTest(['test', 'all', ...flags, '--root', app.root], host.call);

/// A host answering every tool `carina test all` runs, spawning nothing.
///
/// One fake for all three suites, because the whole point of the command is
/// that one invocation drives them in turn: a case that stubbed each suite
/// separately could not tell that the orchestrator wired them together.
///
/// [devices] is what `flutter devices --machine` reports and [simulators]
/// maps a udid to the state `simctl` reports for it. [tracked] is the exit
/// code of `git ls-files --error-unmatch pubspec.lock` and [enforced] that of
/// `flutter pub get --enforce-lockfile`; [unit], [gradle] and [xcodebuild]
/// fail one suite each, and [failing] names the integration device ids whose
/// run exits 1. [noJdk] takes every JDK on the ladder below 17, which is how
/// a case reaches "the native suite could not run" without uninstalling
/// anything. [spy] sees every call on its way past.
RecordingProcessStarter allSuitesHost({
  List<StubDevice> devices = const [],
  Map<String, String> simulators = const {},
  int tracked = 0,
  int enforced = 0,
  int unit = 0,
  int gradle = 0,
  int xcodebuild = 0,
  Set<String> failing = const {},
  bool noJdk = false,
  void Function(RecordedStart call)? spy,
}) {
  // Answered by the fake rather than read off the machine: `locateJdkHome`
  // probes whatever JAVA_HOME the developer exports, so a case that let the
  // real ladder through would pass or fail with the machine it ran on.
  final home = noJdk ? null : jdkHome();
  return RecordingProcessStarter((call) {
    spy?.call(call);
    final tool = p.basename(call.executable);
    if (tool == 'git') return scriptedProcess(exitCode: tracked);
    if (tool == 'adb') return scriptedProcess();
    if (tool == 'java') {
      return scriptedProcess(
        stderr: ['openjdk version "${noJdk ? 11 : 17}.0.9"'],
      );
    }
    if (tool == 'java_home') {
      return home == null
          ? scriptedProcess(exitCode: 1)
          : scriptedProcess(stdout: [home]);
    }
    if (tool == 'which') return scriptedProcess(exitCode: 1);
    if (tool == 'gradlew') {
      // The knob fails the unit task, not the clean prelude: a run where the
      // clean refuses never reaches the branch at all, which is a different
      // case and has its own test.
      return scriptedProcess(
        stdout: const ['BUILD SUCCESSFUL in 3s'],
        exitCode: call.arguments.first == 'clean' ? 0 : gradle,
      );
    }
    if (tool == 'xcodebuild') {
      return scriptedProcess(
        stdout: const ['** TEST SUCCEEDED **'],
        exitCode: xcodebuild,
      );
    }
    if (tool == 'xcrun') {
      if (call.arguments.first == '--find') return scriptedProcess();
      if (call.arguments[1] == 'list') {
        return scriptedProcess(stdout: [_simulatorList(simulators)]);
      }
      return scriptedProcess();
    }
    return switch (call.arguments.first) {
      'pub' => scriptedProcess(exitCode: enforced),
      'devices' => scriptedProcess(stdout: [_deviceList(devices)]),
      'test' when deviceOf(call.arguments) == null => scriptedProcess(
        stdout: const ['All tests passed!'],
        exitCode: unit,
      ),
      _ => scriptedProcess(
        stdout: const ['All tests passed!'],
        exitCode: failing.contains(deviceOf(call.arguments)) ? 1 : 0,
      ),
    };
  });
}

String _simulatorList(Map<String, String> simulators) => jsonEncode({
  'devices': {
    'iOS-18-0': [
      for (final entry in simulators.entries)
        {'udid': entry.key, 'state': entry.value},
    ],
  },
});

String _deviceList(List<StubDevice> devices) => jsonEncode([
  for (final device in devices)
    {
      'id': device.id,
      'name': device.name,
      'targetPlatform': device.platform,
      'emulator': device.virtual,
    },
]);

/// Every call [host] took to [tool], by its basename.
List<RecordedStart> callsTo(RecordingProcessStarter host, String tool) => [
  for (final call in host.calls)
    if (p.basename(call.executable) == tool) call,
];
