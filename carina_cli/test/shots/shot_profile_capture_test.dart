import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/shots/shot_device_scan.dart';
import 'package:carina_cli/src/shots/shot_profile_capture.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/recording_process.dart';
import '../helpers/shots_project.dart';

/// One profile's capture, driven directly: no command runner, no argv, and
/// every tool recorded rather than spawned.
void main() {
  const iphone = (key: 'iphone', platform: 'ios', deviceId: 'UDID-1');

  late String root;
  late TargetApp app;
  late CarinaYaml config;

  void openProject(String path) {
    root = path;
    app = TargetApp.at(path);
    config = CarinaYaml.parse(
      File(app.carinaYaml).readAsStringSync(),
      path: app.carinaYaml,
    );
  }

  setUp(() => openProject(createShotsProject()));

  Future<bool> capture(
    RecordingProcessRunner host, {
    String? flavor,
    List<String> expected = const ['S01', 'S02'],
    List<ResolvedProfile>? frozen,
  }) => captureShotProfile(
    iphone,
    app: app,
    config: config,
    contract: '$root/integration_test/store_assets/shots.json',
    fixtures: '$root/integration_test/store_assets/fixtures',
    flavor: flavor,
    locales: 'en',
    shots: '',
    expected: expected,
    out: '$root/store_assets',
    run: host.call,
    frozen: frozen ?? <ResolvedProfile>[],
  );

  Future<T> recordPrints<T>(List<String> into, Future<T> Function() body) =>
      runZoned(
        body,
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) => into.add(line),
        ),
      );

  test('the whole sequence runs and the shots are delivered', () async {
    final host = shotsHost(root: root).run;

    final delivered = await capture(host);

    expect(delivered, isTrue);
    expect(host.argv.first, 'xcrun simctl uninstall UDID-1 dev.example.demo');
    expect(host.argv.last, 'xcrun simctl status_bar UDID-1 clear');
    expect(
      File('$root/store_assets/1.2.0/en/iphone/S01.png').existsSync(),
      isTrue,
    );
  });

  test('every build the capture runs names the flavor', () async {
    final host = shotsHost(root: root).run;

    await capture(host, flavor: 'prod');

    expect(
      host.argv.where((line) => line.startsWith('flutter')),
      everyElement(contains('--flavor prod')),
    );
  });

  test('the binary that is staged is the binary that is driven', () async {
    final host = shotsHost(root: root).run;

    await capture(host, flavor: 'prod');

    const defines =
        '--dart-define=CARINA_SHOT_DEVICE=iphone '
        '--dart-define=CARINA_SHOT_LOCALES=en '
        '--dart-define=CARINA_SHOT_SHOTS=';
    expect(
      host.argv.singleWhere((line) => line.startsWith('flutter build')),
      'flutter build ios --simulator --debug --flavor prod $defines',
    );
    expect(
      host.argv.singleWhere((line) => line.startsWith('flutter drive')),
      contains(defines),
      reason: 'a differing binary is uninstalled, and the fixtures go with it',
    );
  });

  test('the driver is given an absolute outputs directory', () async {
    final host = shotsHost(root: root).run;
    app = TargetApp.at(p.relative(root));

    await capture(host);

    final drive = host.calls.singleWhere(
      (call) => call.arguments.first == 'drive',
    );
    expect(
      p.isAbsolute(drive.environment!['FLUTTER_TEST_OUTPUTS_DIR']!),
      isTrue,
      reason: 'the driver resolves it against the app root, not this process',
    );
  });

  test('a shot the drive never took fails the profile', () async {
    final host = shotsHost(root: root, missing: {'iphone/S02'}).run;

    expect(await capture(host), isFalse);
  });

  test('a stale PNG from an earlier run never satisfies the gate', () async {
    // What an earlier run left behind, for a shot this run fails to take
    // (`selftest_capture_web_screenshots.sh` case 8a).
    File('$root/build/carina_shots/en/iphone/S02.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync([137, 80, 78, 71]);
    final host = shotsHost(root: root, missing: {'iphone/S02'}).run;
    final printed = <String>[];

    final delivered = await recordPrints(printed, () => capture(host));

    expect(delivered, isFalse);
    expect(printed, contains('MISSING en iphone S02'));
    expect(
      File('$root/store_assets/1.2.0/en/iphone/S02.png').existsSync(),
      isFalse,
      reason: 'a picture of the previous run is not this run\'s shot',
    );
  });

  test('a run missing one shot prints the gap, then the count', () async {
    final host = shotsHost(root: root, missing: {'iphone/S02'}).run;
    final printed = <String>[];

    await recordPrints(printed, () => capture(host));

    expect(
      printed,
      containsAllInOrder(['MISSING en iphone S02', 'en iphone: 1/2 shots']),
    );
  });

  test('a failed drive still restores the status bar', () async {
    final host = shotsHost(root: root, driveFails: {'iphone'}).run;

    expect(await capture(host), isFalse);
    expect(host.argv.last, 'xcrun simctl status_bar UDID-1 clear');
  });

  test('a failed drive still delivers what it photographed', () async {
    final host = shotsHost(root: root, driveFails: {'iphone'}).run;
    final printed = <String>[];

    final delivered = await recordPrints(printed, () => capture(host));

    expect(delivered, isFalse);
    expect(
      File('$root/store_assets/1.2.0/en/iphone/S01.png').existsSync(),
      isTrue,
      reason: 'the build root was emptied first, so every PNG is this run\'s',
    );
    expect(
      printed,
      containsAllInOrder([
        'iphone: copied 2 PNG(s) to $root/store_assets/1.2.0',
        contains('flutter drive'),
      ]),
    );
  });

  test('a freeze that fails halfway is restored too', () async {
    final answers = shotsHost(root: root).run.respond!;
    final host = RecordingProcessRunner(
      (call) => call.arguments.contains('override')
          ? ProcessResult(1, 1, '', 'device not booted')
          : answers(call),
    );
    final frozen = <ResolvedProfile>[];

    expect(await capture(host, frozen: frozen), isFalse);
    expect(host.argv.last, 'xcrun simctl status_bar UDID-1 clear');
    expect(frozen, isEmpty);
  });

  test('a +build suffix is stripped from the printed destination', () async {
    openProject(createShotsProject(version: '1.2.0+3'));
    final host = shotsHost(root: root).run;
    final printed = <String>[];

    await recordPrints(printed, () => capture(host));

    expect(
      printed,
      contains('iphone: copied 2 PNG(s) to $root/store_assets/1.2.0'),
    );
    expect(
      File('$root/store_assets/1.2.0/en/iphone/S01.png').existsSync(),
      isTrue,
    );
  });

  test('a seed run stages the fixtures and drives nothing', () async {
    openProject(createShotsProject(seedTest: true));
    final host = shotsHost(root: root).run;

    final passed = await runShotSeedTest(
      iphone,
      app: app,
      config: config,
      contract: '$root/integration_test/store_assets/shots.json',
      fixtures: '$root/integration_test/store_assets/fixtures',
      flavor: null,
      locales: '',
      shots: '',
      run: host.call,
    );

    expect(passed, isTrue);
    expect(host.argv.first, 'xcrun simctl uninstall UDID-1 dev.example.demo');
    expect(
      host.argv.last,
      'flutter test --no-pub $shotsSeedEntrypoint -d UDID-1',
    );
    expect(host.argv, isNot(contains(startsWith('flutter drive'))));
    expect(host.argv, isNot(contains(contains('status_bar'))));
  });
}
