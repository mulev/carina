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

    // `demo exit` leaves demo mode but leaves the device permitting it.
    // Measured on a physical Redmi: `sysui_demo_allowed` was still 1 long
    // after the run. The shell this ports never undid it either; carina is
    // the golden implementation now, so it does.
    expect(runner.argv, [
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command exit',
      'adb -s emulator-5554 shell settings put global sysui_demo_allowed 0',
    ]);
  });

  group('restoreFrozenStatusBars', () {
    const iphone = (key: 'iphone', deviceId: 'UDID-1', platform: 'ios');
    const android = (
      key: 'android',
      deviceId: 'emulator-5554',
      platform: 'android',
    );

    test('restores every device still frozen, and empties the list', () async {
      // The shell this ports restored on *any* exit path — `trap
      // restore_status_bars EXIT` over a file of frozen devices
      // (`capture_web_screenshots.sh:145,160`). Carina had only a per-profile
      // `finally` and a signal handler, so an exit that left either one
      // behind left a device at 9:41 with nothing to clear it.
      final runner = RecordingProcessRunner();
      final frozen = [iphone, android];

      final restored = await restoreFrozenStatusBars(frozen, run: runner.call);

      expect(restored, isTrue);
      expect(frozen, isEmpty);
      expect(runner.argv.first, 'xcrun simctl status_bar UDID-1 clear');
      expect(runner.argv, hasLength(3));
    });

    test(
      'one device that will not restore does not strand the other',
      () async {
        final runner = RecordingProcessRunner(
          (call) => call.arguments.contains('UDID-1')
              ? ProcessResult(1, 2, '', 'device gone')
              : ProcessResult(1, 0, '', ''),
        );
        final frozen = [iphone, android];

        final restored = await restoreFrozenStatusBars(
          frozen,
          run: runner.call,
        );

        expect(restored, isFalse);
        expect(frozen, isEmpty);
        expect(
          runner.argv.any((call) => call.contains('emulator-5554')),
          isTrue,
        );
      },
    );

    test('an empty list spawns nothing', () async {
      final runner = RecordingProcessRunner();

      expect(await restoreFrozenStatusBars([], run: runner.call), isTrue);
      expect(runner.argv, isEmpty);
    });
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
        'adb -s emulator-5554 shell settings put global sysui_demo_allowed 0',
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
