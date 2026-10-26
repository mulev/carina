import 'dart:io';

import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:carina_cli/src/shots/shot_status_bar.dart';
import 'package:test/test.dart';

import '../helpers/recording_process.dart';

void main() {
  test('iOS is frozen at 9:41, full battery, full signal', () async {
    final runner = RecordingProcessRunner();

    await freezeStatusBar(platform: 'ios', udid: 'UDID-1', run: runner.call);

    expect(runner.argv, [
      'xcrun simctl status_bar UDID-1 override --time 9:41 '
          '--dataNetwork wifi --wifiMode active --wifiBars 3 '
          '--cellularMode active --cellularBars 4 '
          '--batteryState charged --batteryLevel 100',
    ]);
  });

  test('iOS is restored by clearing the override', () async {
    final runner = RecordingProcessRunner();

    await restoreStatusBar(platform: 'ios', udid: 'UDID-1', run: runner.call);

    expect(runner.argv, ['xcrun simctl status_bar UDID-1 clear']);
  });

  test('Android is frozen through demo mode', () async {
    final runner = RecordingProcessRunner();

    await freezeStatusBar(
      platform: 'android',
      udid: 'emulator-5554',
      run: runner.call,
    );

    const demo =
        'adb -s emulator-5554 shell am broadcast '
        '-a com.android.systemui.demo -e command';
    expect(runner.argv, [
      'adb -s emulator-5554 shell settings put global sysui_demo_allowed 1',
      '$demo enter',
      '$demo clock -e hhmm 0941',
      '$demo battery -e level 100 -e plugged false',
      '$demo network -e wifi show -e level 4',
      '$demo network -e mobile show -e datatype none -e level 4',
      '$demo notifications -e visible false',
    ]);
  });

  test('Android is restored by leaving demo mode', () async {
    final runner = RecordingProcessRunner();

    await restoreStatusBar(
      platform: 'android',
      udid: 'emulator-5554',
      run: runner.call,
    );

    expect(runner.argv, [
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command exit',
    ]);
  });

  test('a freeze that fails is loud, naming the device', () async {
    final runner = RecordingProcessRunner(
      (call) => ProcessResult(1, 2, '', 'device not booted'),
    );

    await expectLater(
      freezeStatusBar(platform: 'ios', udid: 'UDID-1', run: runner.call),
      throwsA(isA<ToolchainFailure>()),
    );
  });

  test('a restore that fails is swallowed, so cleanup never masks', () async {
    final runner = RecordingProcessRunner(
      (call) => ProcessResult(1, 2, '', 'device gone'),
    );

    await restoreStatusBar(platform: 'ios', udid: 'UDID-1', run: runner.call);

    expect(runner.argv, hasLength(1));
  });
}
