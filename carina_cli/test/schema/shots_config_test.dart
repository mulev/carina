import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/schema/shots_config.dart';
import 'package:carina_cli/src/schema/yaml_readers.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Reads [source] the way `CarinaYaml.parse` does — plain Dart maps all the
/// way down — so a case asserts on the block rather than on a whole app
/// document.
CarinaShotsConfig _read(String source, {String path = 'carina.yaml'}) =>
    CarinaShotsConfig.read(
      yamlMap(loadYaml(source), 'carina.yaml', path),
      path,
    );

Matcher _schemaError(List<String> fragments) => throwsA(
  isA<CarinaSchemaError>().having(
    (e) => e.toString(),
    'message',
    allOf([for (final fragment in fragments) contains(fragment)]),
  ),
);

const _block = '''
shots:
  profiles:
    iphone: {platform: ios, match: iPhone}
    ipad: {platform: ios, match: iPad}
    android: {platform: android, match: android}
  seed_entrypoint: integration_test/web_screenshots_seed_test.dart
  fixture_dir: web_shot_fixtures
''';

void main() {
  group('CarinaShotsConfig.read', () {
    test('an absent block declares no profile', () {
      final shots = _read('app: {}\n');

      expect(shots.profiles, isEmpty);
      expect(
        shots.seedEntrypoint,
        'integration_test/store_assets_seed_test.dart',
      );
      expect(shots.fixtureDir, 'carina_shot_fixtures');
    });

    test('an empty block keeps the defaults', () {
      final shots = _read('shots: {}\n');

      expect(shots.profiles, isEmpty);
      expect(shots.fixtureDir, 'carina_shot_fixtures');
    });

    test('reads the profiles in declaration order', () {
      final shots = _read(_block);

      expect(shots.profiles.keys, ['iphone', 'ipad', 'android']);
      expect(shots.profiles['android'], (
        platform: 'android',
        match: 'android',
      ));
    });

    test('reads the paths an app names for itself', () {
      final shots = _read(_block);

      expect(
        shots.seedEntrypoint,
        'integration_test/web_screenshots_seed_test.dart',
      );
      expect(shots.fixtureDir, 'web_shot_fixtures');
    });

    test('rejects a key outside the known set, naming both', () {
      expect(
        () => _read('shots:\n  profile: {}\n'),
        _schemaError(['shots', 'profile', 'profiles']),
      );
    });

    test('rejects a profile with no platform', () {
      expect(
        () => _read('shots:\n  profiles:\n    iphone: {match: iPhone}\n'),
        _schemaError(['shots.profiles.iphone.platform', 'is required']),
      );
    });

    test('rejects a profile with no match', () {
      expect(
        () => _read('shots:\n  profiles:\n    iphone: {platform: ios}\n'),
        _schemaError(['shots.profiles.iphone.match', 'is required']),
      );
    });

    test('rejects a profile that is not a mapping', () {
      expect(
        () => _read('shots:\n  profiles:\n    iphone: ios\n'),
        _schemaError(['shots.profiles.iphone']),
      );
    });

    test('names the file the block came from', () {
      expect(
        () => _read('shots:\n  fixture_dir: [a]\n', path: 'apps/demo.yaml'),
        _schemaError(['apps/demo.yaml', 'shots.fixture_dir']),
      );
    });
  });
}
