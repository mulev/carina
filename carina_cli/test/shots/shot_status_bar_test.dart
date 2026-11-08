import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:carina_cli/src/shots/shot_device_scan.dart';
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

  test('a restore that fails reports false instead of throwing', () async {
    // Never throws: cleanup must not mask the failure it cleans up after.
    // But silence was its own bug — a frozen clock outlives the run and only
    // a human looking at the device ever found out (`carina-3f1`).
    final runner = RecordingProcessRunner(
      (call) => ProcessResult(1, 2, '', 'device gone'),
    );

    final restored = await restoreStatusBar(
      platform: 'ios',
      udid: 'UDID-1',
      run: runner.call,
    );

    expect(restored, isFalse);
    expect(runner.argv, hasLength(1));
  });

  test('a restore that works reports true', () async {
    final runner = RecordingProcessRunner();

    expect(
      await restoreStatusBar(platform: 'ios', udid: 'UDID-1', run: runner.call),
      isTrue,
    );
  });

  group('restoreStatusBarsOnSignal', () {
    const iphone = (key: 'iphone', deviceId: 'UDID-1', platform: 'ios');
    const android = (
      key: 'android',
      deviceId: 'emulator-5554',
      platform: 'android',
    );

    /// The handler under an injected signal source, so no case installs one
    /// in the test runner's own process.
    ({
      RecordingProcessRunner runner,
      List<int> codes,
      List<StreamController<ProcessSignal>> sources,
      List<StreamSubscription<ProcessSignal>> handlers,
    })
    watch(List<ResolvedProfile> frozen, {int signals = 1}) {
      final runner = RecordingProcessRunner();
      final codes = <int>[];
      final sources = [
        for (var i = 0; i < signals; i++)
          StreamController<ProcessSignal>.broadcast(),
      ];
      final handlers = restoreStatusBarsOnSignal(
        frozen,
        run: runner.call,
        quit: codes.add,
        signals: [for (final source in sources) source.stream],
      );
      addTearDown(() async {
        for (final handler in handlers) {
          await handler.cancel();
        }
        for (final source in sources) {
          await source.close();
        }
      });
      return (
        runner: runner,
        codes: codes,
        sources: sources,
        handlers: handlers,
      );
    }

    test('an interrupt clears every device still frozen, then exits '
        '130', () async {
      final watched = watch([iphone, android]);

      watched.sources.single.add(ProcessSignal.sigint);
      await pumpEventQueue();

      expect(watched.runner.argv, [
        'xcrun simctl status_bar UDID-1 clear',
        'adb -s emulator-5554 shell am broadcast '
            '-a com.android.systemui.demo -e command exit',
      ]);
      expect(watched.codes, [130]);
    });

    test('a device its own capture already restored is not cleared '
        'twice', () async {
      final frozen = <ResolvedProfile>[iphone];
      final watched = watch(frozen);
      frozen.remove(iphone);

      watched.sources.single.add(ProcessSignal.sigint);
      await pumpEventQueue();

      expect(watched.runner.argv, isEmpty);
      expect(watched.codes, [130]);
    });

    test('one subscription per signal, and cancelling leaves nothing '
        'listening', () async {
      final watched = watch([iphone], signals: 2);

      expect(watched.handlers, hasLength(2));
      for (final handler in watched.handlers) {
        await handler.cancel();
      }
      watched.sources.first.add(ProcessSignal.sigint);
      await pumpEventQueue();

      expect(watched.runner.argv, isEmpty);
      expect(watched.codes, isEmpty);
    });
  });
}
