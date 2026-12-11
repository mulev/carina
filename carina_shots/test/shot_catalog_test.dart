import 'dart:io';

import 'package:carina_shots/carina_shots.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_path_provider.dart';

final String _contract = File('test/fixtures/shots.json').readAsStringSync();

void main() {
  group('parse', () {
    test('reads every shot in contract order', () {
      final catalog = ShotCatalog.parse(_contract);

      expect(catalog.shots.map((shot) => shot.id), ['S01', 'S02', 'S03']);
    });

    test('reads the profiles the contract declares', () {
      final catalog = ShotCatalog.parse(_contract);

      expect(catalog.profiles.keys, ['iphone', 'ipad', 'android']);
      expect(catalog.profiles['ipad'], (platform: 'ios', match: 'iPad'));
    });

    test('captures every shot on declared devices only', () {
      final catalog = ShotCatalog.parse(_contract);

      for (final shot in catalog.shots) {
        expect(shot.devices, isNotEmpty, reason: '${shot.id} has no device');
        for (final device in shot.devices) {
          expect(
            catalog.profiles.keys,
            contains(device),
            reason: '${shot.id} names the undeclared profile $device',
          );
        }
      }
    });

    test('rejects a shot naming a profile the contract does not declare', () {
      expect(
        () => ShotCatalog.parse('''
{"profiles": {"iphone": {"platform": "ios", "match": "iPhone"}},
 "shots": {"S01": {"slug": "a", "state": "b", "devices": ["ipad"],
                   "theme": "light"}}}
'''),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            allOf(contains('S01'), contains('ipad')),
          ),
        ),
      );
    });

    test('rejects a contract with no profiles block', () {
      expect(
        () => ShotCatalog.parse(
          '{"shots": {"S01": {"slug": "a", "state": "b", '
          '"devices": ["iphone"], "theme": "light"}}}',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('defaults optional to false and reads it when present', () {
      final catalog = ShotCatalog.parse(_contract);

      expect(catalog.byId('S01').optional, isFalse);
      expect(catalog.byId('S03').optional, isTrue);
    });

    test('every slug is unique and kebab-case, every state is filled in', () {
      final catalog = ShotCatalog.parse(_contract);
      final slugs = catalog.shots.map((shot) => shot.slug).toList();

      expect(slugs.toSet(), hasLength(slugs.length));
      for (final shot in catalog.shots) {
        expect(shot.slug, matches(r'^[a-z0-9]+(-[a-z0-9]+)*$'));
        expect(shot.state, isNotEmpty);
      }
    });
  });

  group('lookup', () {
    test('devicesFor agrees with byId', () {
      final catalog = ShotCatalog.parse(_contract);

      expect(catalog.devicesFor('S03'), catalog.byId('S03').devices);
      expect(catalog.devicesFor('S03'), ['ipad']);
    });

    test('an id outside the contract throws instead of being skipped', () {
      final catalog = ShotCatalog.parse(_contract);

      expect(() => catalog.byId('S99'), throwsStateError);
    });
  });

  group('loadShotCatalog', () {
    test('reads the contract out of the staged fixture directory', () async {
      final documents = Directory.systemTemp.createTempSync('carina_shots_');
      addTearDown(() => documents.deleteSync(recursive: true));
      Directory('${documents.path}/$shotFixtureDirName').createSync();
      File(
        '${documents.path}/$shotFixtureDirName/$shotsFixtureName',
      ).writeAsStringSync(_contract);
      installFakePathProvider(documents.path);

      final catalog = await loadShotCatalog();

      expect(catalog.shots.map((shot) => shot.id), ['S01', 'S02', 'S03']);
    });
  });
}
