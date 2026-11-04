import 'dart:io';

import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:carina_cli/src/shots/shot_fixture_staging.dart';
import 'package:test/test.dart';

import '../helpers/recording_process.dart';

const _container = '/Users/dev/Library/Devices/UDID-1/data';

void main() {
  Future<void> stage(
    RecordingProcessRunner runner, {
    required String platform,
    String? flavor,
    List<String> dartDefines = const [],
    String? fixturesDir = '/app/integration_test/store_assets/fixtures',
  }) => stageShotFixtures(
    platform: platform,
    deviceId: platform == 'ios' ? 'UDID-1' : 'emulator-5554',
    applicationId: 'dev.example.demo',
    projectRoot: '/app',
    flavor: flavor,
    dartDefines: dartDefines,
    fixturesDir: fixturesDir,
    contractPath: '/app/integration_test/store_assets/shots.json',
    run: runner.call,
  );

  RecordingProcessRunner containerRunner({int lookupExit = 0}) =>
      RecordingProcessRunner(
        (call) => call.arguments.contains('get_app_container')
            ? ProcessResult(1, lookupExit, '$_container\n', 'no container')
            : ProcessResult(1, 0, '', ''),
      );

  test(
    'iOS builds, installs, finds the container, clears it and copies',
    () async {
      final runner = containerRunner();

      await stage(runner, platform: 'ios');

      expect(runner.argv, [
        'flutter build ios --simulator --debug',
        'flutter install --debug -d UDID-1',
        'xcrun simctl get_app_container UDID-1 dev.example.demo data',
        'rm -rf $_container/Documents/carina_shot_fixtures',
        'mkdir -p $_container/Documents/carina_shot_fixtures',
        'cp -R /app/integration_test/store_assets/fixtures/. '
            '$_container/Documents/carina_shot_fixtures/',
        'cp /app/integration_test/store_assets/shots.json '
            '$_container/Documents/carina_shot_fixtures/shots.json',
      ]);
      expect(runner.calls.first.workingDirectory, '/app');
    },
  );

  test('the install never runs against an app nobody built', () async {
    final runner = containerRunner();

    await stage(runner, platform: 'android');

    final argv = runner.argv;
    expect(
      argv.indexWhere((line) => line.startsWith('flutter build')),
      lessThan(argv.indexWhere((line) => line.startsWith('flutter install'))),
      reason: 'flutter install does not build, it fails on a missing binary',
    );
  });

  test('a flavored app is built and installed with its flavor', () async {
    final runner = containerRunner();

    await stage(runner, platform: 'ios', flavor: 'prod');

    expect(runner.argv.take(2), [
      'flutter build ios --simulator --debug --flavor prod',
      'flutter install --debug --flavor prod -d UDID-1',
    ]);
  });

  test('the build carries the defines the drive will use', () async {
    final runner = containerRunner();

    await stage(
      runner,
      platform: 'android',
      dartDefines: const ['--dart-define=CARINA_SHOT_DEVICE=android'],
    );

    expect(
      runner.argv.first,
      'flutter build apk --debug --dart-define=CARINA_SHOT_DEVICE=android',
    );
  });

  test('Android pushes, then copies under run-as', () async {
    final runner = containerRunner();

    await stage(runner, platform: 'android');

    expect(runner.argv, [
      'flutter build apk --debug',
      'flutter install --debug -d emulator-5554',
      'adb -s emulator-5554 shell rm -rf /data/local/tmp/carina_shot_fixtures',
      'adb -s emulator-5554 push '
          '/app/integration_test/store_assets/fixtures '
          '/data/local/tmp/carina_shot_fixtures',
      'adb -s emulator-5554 push '
          '/app/integration_test/store_assets/shots.json '
          '/data/local/tmp/carina_shot_fixtures/shots.json',
      'adb -s emulator-5554 shell run-as dev.example.demo sh -c '
          "'rm -rf app_flutter/carina_shot_fixtures; mkdir -p app_flutter; "
          "cp -r /data/local/tmp/carina_shot_fixtures app_flutter/'",
    ]);
  });

  test('a failed container lookup aborts before any copy', () async {
    final runner = containerRunner(lookupExit: 1);

    await expectLater(
      stage(runner, platform: 'ios'),
      throwsA(isA<ToolchainFailure>()),
    );
    expect(runner.argv, hasLength(3));
  });

  test('an app with no fixture tree still gets its contract', () async {
    final runner = containerRunner();

    await stage(runner, platform: 'ios', fixturesDir: null);

    expect(runner.argv.where((line) => line.startsWith('cp -R')), isEmpty);
    expect(runner.argv.last, startsWith('cp /app/integration_test'));
  });

  test('an unknown platform is refused rather than half-staged', () async {
    final runner = containerRunner();

    await expectLater(stage(runner, platform: 'windows'), throwsArgumentError);
    expect(runner.argv, isEmpty);
  });
}
