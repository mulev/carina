import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/shots/shot_profile_capture.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/recording_process.dart';
import '../helpers/shots_project.dart';

/// One profile's capture, driven directly: no command runner, no argv, and
/// every tool recorded rather than spawned.
void main() {
  late String root;
  late TargetApp app;
  late CarinaYaml config;

  setUp(() {
    root = createShotsProject();
    app = TargetApp.at(root);
    config = CarinaYaml.parse(
      File(app.carinaYaml).readAsStringSync(),
      path: app.carinaYaml,
    );
  });

  Future<bool> capture(RecordingProcessRunner host, {String? flavor}) =>
      captureShotProfile(
        (key: 'iphone', platform: 'ios', deviceId: 'UDID-1'),
        app: app,
        config: config,
        contract: '$root/integration_test/store_assets/shots.json',
        fixtures: '$root/integration_test/store_assets/fixtures',
        flavor: flavor,
        locales: 'en',
        shots: '',
        expected: ['S01', 'S02'],
        out: '$root/store_assets',
        run: host.call,
      );

  test('the whole sequence runs and the shots are delivered', () async {
    final host = shotsHost(root: root);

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
    final host = shotsHost(root: root);

    await capture(host, flavor: 'prod');

    expect(
      host.argv.where((line) => line.startsWith('flutter')),
      everyElement(contains('--flavor prod')),
    );
  });

  test('the binary that is staged is the binary that is driven', () async {
    final host = shotsHost(root: root);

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
    final host = shotsHost(root: root);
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
    final host = shotsHost(root: root, missing: {'iphone/S02'});

    expect(await capture(host), isFalse);
  });

  test('a failed drive still restores the status bar', () async {
    final host = shotsHost(root: root, driveFails: {'iphone'});

    expect(await capture(host), isFalse);
    expect(host.argv.last, 'xcrun simctl status_bar UDID-1 clear');
  });
}
