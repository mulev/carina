import 'dart:convert';

import 'package:carina_cli/src/devices/emulator.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/testing/dependency_resolution.dart';
import 'package:carina_cli/src/testing/integration_command.dart';
import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:test/test.dart';

import '../helpers/integration_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/sample_app.dart';

/// A host that answers the probes [EmulatorControl] and the device scan make.
///
/// `emulator -list-avds` names one AVD; `adb devices` reports it attached
/// only once [booted] is true, which is how `ensureRunning` decides the boot
/// finished. The scan sees [devices], which the caller leaves empty when the
/// AVD never comes up.
RecordingProcessStarter avdHost({
  required bool Function() booted,
  List<StubDevice> devices = const [],
}) => RecordingProcessStarter((call) {
  if (call.executable == 'emulator') {
    return scriptedProcess(stdout: const ['Pixel_8']);
  }
  if (call.executable == 'adb') {
    if (call.arguments.first == 'devices') {
      return scriptedProcess(
        stdout: [
          'List of devices attached',
          if (booted()) 'emulator-5554\tdevice',
        ],
      );
    }
    return scriptedProcess(stdout: const ['1']);
  }
  if (call.executable == 'xcrun') {
    return scriptedProcess(
      stdout: [
        jsonEncode({
          'devices': {'iOS-18-0': <Map<String, String>>[]},
        }),
      ],
    );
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
  return scriptedProcess(stdout: const ['All tests passed!']);
});

Future<SuiteVerdict> runSuite(
  RecordingProcessStarter host, {
  required TargetApp app,
  required Future<void> Function(String, List<String>) startEmulator,
}) => runIntegrationSuite(
  app: app,
  config: configOf(app),
  starter: host.call,
  log: RunLog.create(appRoot: app.root, kind: 'all_tests'),
  dependencies: DependencyResolution(starter: host.call),
  androidDevice: 'Pixel_8',
  skipIos: true,
  avds: EmulatorControl(
    starter: host.call,
    detached: startEmulator,
    bootTimeout: const Duration(milliseconds: 300),
    poll: const Duration(milliseconds: 10),
  ),
);

void main() {
  test(
    'a named AVD is started before the device scan reads the list',
    () async {
      // The scan lists *attached* devices, and a stopped AVD is not one. Boot
      // it after the scan and `--android-device Pixel_8` answers "not
      // attached" about a device carina knows how to start.
      final app = integrationApp();
      var booted = false;
      final host = avdHost(
        booted: () => booted,
        devices: const [
          (
            id: 'emulator-5554',
            name: 'Pixel_8',
            platform: 'android-arm64',
            virtual: true,
          ),
        ],
      );

      await runSuite(
        host,
        app: app,
        startEmulator: (executable, arguments) async {
          expect(executable, 'emulator');
          expect(arguments, contains('Pixel_8'));
          booted = true;
        },
      );

      final listAt = host.calls.indexWhere(
        (call) => call.executable == 'emulator',
      );
      final scanAt = host.calls.indexWhere(
        (call) => call.executable != 'adb' && call.arguments.first == 'devices',
      );
      expect(listAt, isNot(-1), reason: 'the AVD list was never read');
      expect(scanAt, isNot(-1), reason: 'the device scan never ran');
      expect(
        listAt,
        lessThan(scanAt),
        reason: 'the AVD started after the scan',
      );
    },
  );

  test('an AVD that never finishes booting does not reach a build', () async {
    final app = integrationApp();
    final host = avdHost(booted: () => false);
    var started = false;

    final outcome = await runSuite(
      host,
      app: app,
      startEmulator: (executable, arguments) async => started = true,
    );

    expect(started, isTrue, reason: 'the AVD was never started');
    expect(outcome.isFailure, isTrue);
    expect(outcome.reason, contains('Pixel_8'));
    expect(
      host.calls.where((call) => call.arguments.contains('drive')),
      isEmpty,
      reason: 'a build was spent on a device that never came up',
    );
  });
}
