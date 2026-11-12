import 'dart:io';

import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:test/test.dart';

import '../helpers/shots_project.dart';

void main() {
  test('the command is registered on the carina runner', () {
    expect(CarinaCommandRunner().commands.keys, contains('shots'));
  });

  test('--locales is required', () async {
    final root = createShotsProject();

    final run = await runShots([
      'shots',
      '--root',
      root,
    ], shotsHost(root: root));

    expect(run.code, 2);
    expect(run.out, contains('--locales'));
  });

  test('an app that declares no profile is refused, naming the '
      'block', () async {
    final root = createShotsProject(profiles: '');
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
    ], host);

    expect(run.code, 2);
    expect(run.out, contains('shots:'));
    expect(host.run.argv, isEmpty);
    expect(host.start.argv, isEmpty);
  });

  test('an unknown profile fails before any device is touched', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'tablet',
    ], host);

    expect(run.code, 2);
    expect(run.out, contains('tablet'));
    expect(host.run.argv, isEmpty);
  });

  test(
    'a project without the dev_dependency fails before any device',
    () async {
      final root = createShotsProject(withCarinaShots: false);
      final host = shotsHost(root: root);

      final run = await runShots([
        'shots',
        '--root',
        root,
        '--locales',
        'en',
      ], host);

      expect(run.code, 2);
      expect(run.out, contains('carina_shots'));
      expect(host.run.argv, isEmpty);
    },
  );

  test('a missing contract fails before any device is touched', () async {
    final root = createShotsProject();
    File('$root/integration_test/store_assets/shots.json').deleteSync();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
    ], host);

    expect(run.code, 2);
    expect(host.run.argv, isEmpty);
  });

  test('an explicit fixtures path that does not exist is refused', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--fixtures',
      'integration_test/nowhere',
    ], host);

    expect(run.code, 2);
    expect(host.run.argv, isEmpty);
  });

  test(
    'a profile the --shots list leaves with nothing fails before any device',
    () async {
      // S02 is an iphone shot, so --shots S02 leaves the android profile with
      // an empty gate. Capturing it would photograph nothing and report a
      // complete run (`selftest_capture_web_screenshots.sh` case 4b).
      final root = createShotsProject();
      final host = shotsHost(root: root);

      final run = await runShots([
        'shots',
        '--root',
        root,
        '--locales',
        'en',
        '--shots',
        'S02',
      ], host);

      expect(run.code, 2);
      expect(run.out, contains('android'));
      expect(host.run.argv, isEmpty);
      expect(host.start.argv, isEmpty);
    },
  );

  test('profiles are captured in declaration order', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
    ], host);

    expect(run.code, 0);
    expect(
      host.run.argv
          .where((line) => line.startsWith('flutter drive'))
          .map(
            (line) => line.contains('CARINA_SHOT_DEVICE=iphone')
                ? 'iphone'
                : 'android',
          ),
      ['iphone', 'android'],
    );
  });

  test('a relative --out lands under --root', () async {
    // The shell runner resolved --out against $PWD; carina resolves it
    // against --root, which is what makes one Makefile line work from any
    // directory (`shots_command.dart:155-157`).
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'iphone',
      '--out',
      'store_assets',
    ], host);

    expect(run.code, 0, reason: run.out);
    expect(
      File('$root/store_assets/1.2.0/en/iphone/S01.png').existsSync(),
      isTrue,
      reason: 'resolved against this process, the tree would land in cwd',
    );
  });

  test('the status bar is restored when a drive fails', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root, driveFails: {'iphone'});

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'iphone',
    ], host);

    expect(run.code, 1);
    expect(host.run.argv.last, 'xcrun simctl status_bar UDID-1 clear');
  });

  test('a missing shot makes the whole run fail', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root, missing: {'iphone/S02'});

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'iphone',
    ], host);

    expect(run.code, 1);
    expect(run.out, contains('MISSING en iphone S02'));
  });

  test('a profile with no device is reported and fails the run', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root, devices: [shotsDevices.first]);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
    ], host);

    expect(run.code, 1);
    expect(run.out, contains('android'));
  });

  test('--device pins a profile to a device the scan never saw', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root, devices: const []);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'iphone',
      '--device',
      'iphone=MY-SIM',
    ], host);

    expect(run.code, 0);
    expect(host.run.argv, contains(contains('-d MY-SIM')));
  });

  test(
    'a flavored app is installed and driven with its store flavor',
    () async {
      final root = createShotsProject(flavors: ['prod', 'fixtures']);
      final host = shotsHost(root: root);

      final run = await runShots([
        'shots',
        '--root',
        root,
        '--locales',
        'en',
        '--profile',
        'iphone',
      ], host);

      expect(run.code, 0);
      expect(host.run.argv, contains(startsWith('flutter install')));
      for (final line in host.run.argv.where(
        (line) =>
            line.startsWith('flutter install') ||
            line.startsWith('flutter drive'),
      )) {
        expect(line, contains('--flavor prod'));
      }
    },
  );

  test('a flavorless app is driven with no flavor at all', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'iphone',
    ], host);

    expect(run.code, 0);
    expect(host.run.argv, isNot(contains(contains('--flavor'))));
  });

  test('--flavor overrides what the app declares', () async {
    final root = createShotsProject(flavors: ['prod', 'fixtures']);
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'iphone',
      '--flavor',
      'fixtures',
    ], host);

    expect(run.code, 0);
    expect(host.run.argv, contains(contains('--flavor fixtures')));
    expect(host.run.argv, isNot(contains(contains('--flavor prod'))));
  });

  test('flavors carina cannot choose between are refused', () async {
    final root = createShotsProject(flavors: ['dev', 'live']);
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'iphone',
    ], host);

    expect(run.code, 2);
    expect(
      run.out,
      allOf(contains('dev'), contains('live'), contains('--flavor')),
    );
    expect(host.run.argv, isNot(contains(startsWith('flutter install'))));
  });
}
