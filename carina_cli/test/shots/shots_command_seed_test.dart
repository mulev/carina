import 'dart:io';

import 'package:test/test.dart';

import '../helpers/shots_project.dart';

/// `carina shots --seed-test`: the mode that stages a fixture and checks it
/// with the app's own seed test instead of photographing anything.
///
/// The pair below is an app whose profiles outrun its contract: three
/// profiles declared, and a shot list that names only two of them.
const _withIpad = '''
{
  "shots": {
    "S01": {"slug": "collection-grid", "state": "Grid",
            "devices": ["iphone", "android"], "theme": "light"}
  }
}
''';

const _ipadProfiles = '''
    iphone: {platform: ios, match: iPhone}
    ipad: {platform: ios, match: iPad}
    android: {platform: android, match: android}''';

const _ipadDevice = (
  id: 'UDID-2',
  name: 'iPad Pro 13-inch (M4)',
  platform: 'ios',
  virtual: true,
);

void main() {
  test('the seed test is run on the resolved device, and nothing is '
      'photographed', () async {
    final root = createShotsProject(seedTest: true);
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--seed-test',
      '--profile',
      'iphone',
      '--out',
      '$root/store_assets',
    ], host);

    expect(run.code, 0, reason: run.out);
    expect(
      host.run.argv,
      contains('flutter test --no-pub $shotsSeedEntrypoint -d UDID-1'),
    );
    expect(host.run.argv, isNot(contains(startsWith('flutter drive'))));
    expect(host.run.argv, isNot(contains(contains('status_bar'))));
    expect(Directory('$root/store_assets').existsSync(), isFalse);
  });

  test('a seed run needs no --locales', () async {
    final root = createShotsProject(seedTest: true);
    final host = shotsHost(root: root);

    final run = await runShots(['shots', '--root', root, '--seed-test'], host);

    expect(run.code, 0, reason: run.out);
  });

  test('a flavored app names its flavor on the seed test', () async {
    final root = createShotsProject(seedTest: true, flavors: ['prod', 'fix']);
    final host = shotsHost(root: root);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--seed-test',
      '--profile',
      'iphone',
    ], host);

    expect(run.code, 0, reason: run.out);
    expect(
      host.run.argv,
      contains(
        'flutter test --no-pub $shotsSeedEntrypoint --flavor prod -d UDID-1',
      ),
    );
  });

  test('a project with no seed test exits 2 before any device', () async {
    final root = createShotsProject();
    final host = shotsHost(root: root);

    final run = await runShots(['shots', '--root', root, '--seed-test'], host);

    expect(run.code, 2);
    expect(run.out, contains(shotsSeedEntrypoint));
    expect(host.run.argv, isEmpty);
    expect(host.start.argv, isEmpty);
  });

  test('the "no shot for this profile" gate does not fire in seed '
      'mode', () async {
    final root = createShotsProject(
      contract: _withIpad,
      profiles: _ipadProfiles,
      seedTest: true,
    );
    final host = shotsHost(root: root, devices: [...shotsDevices, _ipadDevice]);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--seed-test',
      '--profile',
      'ipad',
    ], host);

    expect(run.code, 0, reason: run.out);
    expect(
      host.run.argv,
      contains('flutter test --no-pub $shotsSeedEntrypoint -d UDID-2'),
    );
  });

  test('without --seed-test a profile the contract has no shot for is '
      'refused', () async {
    final root = createShotsProject(
      contract: _withIpad,
      profiles: _ipadProfiles,
    );
    final host = shotsHost(root: root, devices: [...shotsDevices, _ipadDevice]);

    final run = await runShots([
      'shots',
      '--root',
      root,
      '--locales',
      'en',
      '--profile',
      'ipad',
    ], host);

    expect(run.code, 2);
    expect(run.out, contains('ipad'));
  });
}
