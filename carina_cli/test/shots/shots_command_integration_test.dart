import 'dart:io';

import 'package:test/test.dart';

import '../helpers/shots_project.dart';

/// `carina shots` end to end over a real project tree, with every process
/// recorded and none spawned: one iOS profile, one Android profile, two
/// locales, and the delivered tree checked file by file.
void main() {
  test('captures both profiles and delivers every shot', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en,de',
      '--out',
      '$root/store_assets',
    ], host);

    expect(run.code, 0, reason: run.out);

    expect(
      host.start.argv,
      [
        'flutter devices --machine --device-connection=attached',
        'xcrun simctl list devices --json',
      ],
      reason:
          'the scan is attached-only, so a wireless device never reaches '
          'a profile',
    );
    expect(host.run.argv, [
      'xcrun simctl uninstall UDID-1 dev.example.demo',
      'flutter build ios --simulator --debug '
          '--dart-define=CARINA_SHOT_DEVICE=iphone '
          '--dart-define=CARINA_SHOT_LOCALES=en,de '
          '--dart-define=CARINA_SHOT_SHOTS=',
      'flutter install --debug -d UDID-1',
      'xcrun simctl get_app_container UDID-1 dev.example.demo data',
      'rm -rf $root/container/Documents/carina_shot_fixtures',
      'mkdir -p $root/container/Documents/carina_shot_fixtures',
      'cp -R $root/integration_test/store_assets/fixtures/. '
          '$root/container/Documents/carina_shot_fixtures/',
      'cp $root/integration_test/store_assets/shots.json '
          '$root/container/Documents/carina_shot_fixtures/shots.json',
      'xcrun simctl status_bar UDID-1 override --time 9:41 '
          '--dataNetwork wifi --wifiMode active --wifiBars 3 '
          '--cellularMode active --cellularBars 4 '
          '--batteryState charged --batteryLevel 100',
      'flutter drive --no-pub '
          '--driver=test_driver/store_assets_driver.dart '
          '--target=integration_test/store_assets_test.dart '
          '--dart-define=CARINA_SHOT_DEVICE=iphone '
          '--dart-define=CARINA_SHOT_LOCALES=en,de '
          '--dart-define=CARINA_SHOT_SHOTS= '
          '-d UDID-1',
      'xcrun simctl status_bar UDID-1 clear',
      'adb -s emulator-5554 shell pm clear dev.example.demo',
      'flutter build apk --debug '
          '--dart-define=CARINA_SHOT_DEVICE=android '
          '--dart-define=CARINA_SHOT_LOCALES=en,de '
          '--dart-define=CARINA_SHOT_SHOTS=',
      'flutter install --debug -d emulator-5554',
      'adb -s emulator-5554 shell rm -rf /data/local/tmp/carina_shot_fixtures',
      'adb -s emulator-5554 push '
          '$root/integration_test/store_assets/fixtures '
          '/data/local/tmp/carina_shot_fixtures',
      'adb -s emulator-5554 push '
          '$root/integration_test/store_assets/shots.json '
          '/data/local/tmp/carina_shot_fixtures/shots.json',
      'adb -s emulator-5554 shell run-as dev.example.demo sh -c '
          "'rm -rf app_flutter/carina_shot_fixtures; mkdir -p app_flutter; "
          "cp -r /data/local/tmp/carina_shot_fixtures app_flutter/'",
      'adb -s emulator-5554 shell settings put global sysui_demo_allowed 1',
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command enter',
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command clock -e hhmm 0941',
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command battery '
          '-e level 100 -e plugged false',
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command network '
          '-e wifi show -e level 4',
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command network '
          '-e mobile show -e datatype none -e level 4',
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command notifications '
          '-e visible false',
      'flutter drive --no-pub '
          '--driver=test_driver/store_assets_driver.dart '
          '--target=integration_test/store_assets_test.dart '
          '--dart-define=CARINA_SHOT_DEVICE=android '
          '--dart-define=CARINA_SHOT_LOCALES=en,de '
          '--dart-define=CARINA_SHOT_SHOTS= '
          '-d emulator-5554',
      'adb -s emulator-5554 shell am broadcast '
          '-a com.android.systemui.demo -e command exit',
      'adb -s emulator-5554 shell settings put global sysui_demo_allowed 0',
    ]);

    expect(
      Directory('$root/store_assets')
          .listSync(recursive: true)
          .whereType<File>()
          .map((file) => file.path.substring(root.length + 1))
          .toList()
        ..sort(),
      [
        'store_assets/1.2.0/de/android/S01.png',
        'store_assets/1.2.0/de/iphone/S01.png',
        'store_assets/1.2.0/de/iphone/S02.png',
        'store_assets/1.2.0/en/android/S01.png',
        'store_assets/1.2.0/en/iphone/S01.png',
        'store_assets/1.2.0/en/iphone/S02.png',
      ],
    );
    expect(
      File('$root/store_assets/1.2.0/en/iphone/S01.png').readAsBytesSync(),
      [137, 80, 78, 71],
    );
  });

  test('--parallel delivers the same tree, one branch per platform', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en,de',
      '--out',
      '$root/store_assets',
      '--parallel',
    ], host);

    expect(run.code, 0, reason: run.out);
    expect(
      Directory('$root/store_assets')
          .listSync(recursive: true)
          .whereType<File>()
          .map((file) => file.path.substring(root.length + 1))
          .toList()
        ..sort(),
      [
        'store_assets/1.2.0/de/android/S01.png',
        'store_assets/1.2.0/de/iphone/S01.png',
        'store_assets/1.2.0/de/iphone/S02.png',
        'store_assets/1.2.0/en/android/S01.png',
        'store_assets/1.2.0/en/iphone/S01.png',
        'store_assets/1.2.0/en/iphone/S02.png',
      ],
    );

    final logs = RegExp('Logs: (.+)').firstMatch(run.out)!.group(1)!;
    expect(
      File('$logs/iphone_summary.log').readAsStringSync(),
      contains('iphone: copied 4 PNG(s)'),
    );
    expect(
      File('$logs/android_summary.log').readAsStringSync(),
      contains('android: copied 2 PNG(s)'),
    );
    expect(
      run.out.indexOf('iphone: copied'),
      lessThan(run.out.indexOf('android: copied')),
      reason: 'the transcript reads in contract order, not finish order',
    );
  });
}
