import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/schema/tests_config.dart';
import 'package:carina_cli/src/schema/yaml_readers.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Reads [source] the way `CarinaYaml.parse` does — plain Dart maps all the
/// way down — so a case asserts on the block rather than on a whole app
/// document.
CarinaTestsConfig _read(String source, {String path = 'carina.yaml'}) =>
    CarinaTestsConfig.read(
      yamlMap(loadYaml(source), 'carina.yaml', path),
      path,
    );

/// Wraps [block] as the body of a `tests:` key, indented two spaces.
String _tests(String block) =>
    'tests:\n${block.split('\n').map((line) => '  $line').join('\n')}\n';

Matcher _schemaError(List<String> fragments) => throwsA(
  isA<CarinaSchemaError>().having(
    (e) => e.toString(),
    'message',
    allOf([for (final fragment in fragments) contains(fragment)]),
  ),
);

void main() {
  group('CarinaTestsConfig.read', () {
    test('reads every key a block declares', () {
      final tests = _read(
        _tests('''
flavor: fixtures
gradle_unit_task: ":app:testProdDebugUnitTest"
integration_entrypoint: integration_test/smoke.dart
device_only: [gesture_test.dart]
exclude_tags: [capture]
noise: '^(🐛|⚠)'
'''),
      );

      expect(tests.flavor, 'fixtures');
      expect(tests.gradleUnitTask, ':app:testProdDebugUnitTest');
      expect(tests.integrationEntrypoint, 'integration_test/smoke.dart');
      expect(tests.deviceOnly, ['gesture_test.dart']);
      expect(tests.excludeTags, ['capture']);
      expect(tests.noise!.hasMatch('🐛 boot'), isTrue);
      expect(tests.noise!.hasMatch('00:03 +4: loaded'), isFalse);
    });

    test('an absent block is the documented defaults', () {
      final tests = _read('platforms: [ios]\n');

      expect(tests.flavor, isNull);
      expect(tests.gradleUnitTask, ':app:testDebugUnitTest');
      expect(tests.integrationEntrypoint, 'integration_test/all_tests.dart');
      expect(tests.deviceOnly, isEmpty);
      expect(tests.excludeTags, isEmpty);
      expect(tests.noise, isNull);
    });

    test('an empty block reads the same defaults', () {
      final tests = _read('tests: {}\n');

      expect(tests.flavor, isNull);
      expect(tests.gradleUnitTask, ':app:testDebugUnitTest');
      expect(tests.integrationEntrypoint, 'integration_test/all_tests.dart');
      expect(tests.deviceOnly, isEmpty);
      expect(tests.excludeTags, isEmpty);
      expect(tests.noise, isNull);
    });

    test('a partial block leaves every other key at its default', () {
      final tests = _read(_tests('exclude_tags: [capture]'));

      expect(tests.excludeTags, ['capture']);
      expect(tests.flavor, isNull);
      expect(tests.gradleUnitTask, ':app:testDebugUnitTest');
      expect(tests.integrationEntrypoint, 'integration_test/all_tests.dart');
      expect(tests.deviceOnly, isEmpty);
      expect(tests.noise, isNull);
    });

    test('rejects a key outside the known set, naming both', () {
      expect(
        () => _read(_tests('exclude_tag: [capture]')),
        _schemaError(['exclude_tag', 'carina.yaml', 'exclude_tags']),
      );
    });

    test('rejects a noise pattern Dart cannot compile, at parse time', () {
      expect(
        () => _read(_tests("noise: '^(🐛'")),
        _schemaError(['tests.noise', 'carina.yaml']),
      );
    });

    test('rejects a string key holding a list', () {
      expect(
        () => _read(_tests('flavor: [fixtures]')),
        _schemaError(['tests.flavor', 'must be a string']),
      );
    });

    test('rejects a list key holding a string', () {
      expect(
        () => _read(_tests('device_only: gesture_test.dart')),
        _schemaError(['tests.device_only', 'must be a list of strings']),
      );
    });

    test('rejects a list entry that is not a string', () {
      expect(
        () => _read(_tests('exclude_tags: [1]')),
        _schemaError(['tests.exclude_tags', '1']),
      );
    });

    test('rejects a block that is not a mapping', () {
      expect(
        () => _read('tests: hello\n'),
        _schemaError(['tests', 'carina.yaml', 'is not a mapping']),
      );
    });

    test('names the file the block came from', () {
      expect(
        () => _read(_tests('flavor: [fixtures]'), path: 'app/carina.yaml'),
        _schemaError(['app/carina.yaml', 'tests.flavor']),
      );
    });
  });
}
