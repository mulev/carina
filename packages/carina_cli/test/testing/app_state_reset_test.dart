import 'dart:io';

import 'package:carina_cli/src/testing/app_state_reset.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

void main() {
  const applicationId = 'dev.madbunnies.carina_example';
  const bundleId = 'dev.madbunnies.carinaexample';

  test('Android clears the application id, never the bundle id', () async {
    final starter = RecordingProcessStarter();

    await resetAppState(
      platform: 'android',
      deviceId: 'AND1',
      appId: applicationId,
      isVirtual: false,
      starter: starter.call,
      log: RecordingStdout(),
    );

    expect(starter.argv, ['adb -s AND1 shell pm clear $applicationId']);
  });

  test('a simulator is uninstalled by bundle id', () async {
    final starter = RecordingProcessStarter();

    await resetAppState(
      platform: 'ios',
      deviceId: 'IOS1',
      appId: bundleId,
      isVirtual: true,
      starter: starter.call,
      log: RecordingStdout(),
    );

    expect(starter.argv, ['xcrun simctl uninstall IOS1 $bundleId']);
  });

  test('a physical iPhone gets no simctl call and is told why', () async {
    final starter = RecordingProcessStarter();
    final log = RecordingStdout();

    await resetAppState(
      platform: 'ios',
      deviceId: 'IOS1',
      appId: bundleId,
      isVirtual: false,
      starter: starter.call,
      log: log,
    );

    expect(starter.calls, isEmpty);
    expect(log.text, contains('physical device'));
  });

  test('cleanup is Android-only — the asymmetry is the behaviour', () async {
    final android = RecordingProcessStarter();
    final ios = RecordingProcessStarter();

    await cleanupAppState(
      platform: 'android',
      deviceId: 'AND1',
      appId: applicationId,
      starter: android.call,
    );
    await cleanupAppState(
      platform: 'ios',
      deviceId: 'IOS1',
      appId: bundleId,
      starter: ios.call,
    );

    expect(android.argv, ['adb -s AND1 shell pm clear $applicationId']);
    expect(ios.calls, isEmpty);
  });

  test('a non-zero exit does not fail the run', () async {
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(exitCode: 1),
    );

    await expectLater(
      resetAppState(
        platform: 'android',
        deviceId: 'AND1',
        appId: applicationId,
        isVirtual: false,
        starter: starter.call,
        log: RecordingStdout(),
      ),
      completes,
    );
  });

  test('a machine without adb does not fail the run', () async {
    // The first run on a device has nothing to clear, and a developer with no
    // platform-tools on PATH is not a failed suite either.
    final starter = RecordingProcessStarter((call) {
      throw ProcessException(call.executable, call.arguments, 'not found', 2);
    });

    await expectLater(
      cleanupAppState(
        platform: 'android',
        deviceId: 'AND1',
        appId: applicationId,
        starter: starter.call,
      ),
      completes,
    );
  });
}
