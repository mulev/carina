import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/schema/run_config.dart';
import 'package:carina_cli/src/schema/yaml_readers.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Reads [source] the way `CarinaYaml.parse` does — plain Dart maps all the
/// way down — so a case asserts on the block rather than on a whole app
/// document.
CarinaRunConfig _read(String source, {String path = 'carina.yaml'}) =>
    CarinaRunConfig.read(yamlMap(loadYaml(source), 'carina.yaml', path), path);

Matcher _schemaError(List<String> fragments) => throwsA(
  isA<CarinaSchemaError>().having(
    (e) => e.toString(),
    'message',
    allOf([for (final fragment in fragments) contains(fragment)]),
  ),
);

void main() {
  group('CarinaRunConfig.read', () {
    test('an absent block declares nothing', () {
      final run = _read('platforms: [ios]\n');

      expect(run.flavor, isNull);
      expect(run.dartDefineFile, isNull);
    });

    test('an empty block declares nothing either', () {
      final run = _read('run: {}\n');

      expect(run.flavor, isNull);
      expect(run.dartDefineFile, isNull);
    });

    test('reads the flavor a launch builds', () {
      expect(_read('run:\n  flavor: prod\n').flavor, 'prod');
    });

    test('reads the define file verbatim, unresolved', () {
      // Resolution against the app root is the command's job: the block is
      // parsed without a filesystem in sight.
      expect(
        _read(
          'run:\n  dart_define_file: dart_defines.dev.json\n',
        ).dartDefineFile,
        'dart_defines.dev.json',
      );
    });

    test('reads both keys at once', () {
      final run = _read('''
run:
  flavor: prod
  dart_define_file: config/dev.json
''');

      expect(run.flavor, 'prod');
      expect(run.dartDefineFile, 'config/dev.json');
    });

    test('rejects a key outside the known set, naming both', () {
      expect(
        () => _read('run:\n  flavour: prod\n'),
        _schemaError(['flavour', 'carina.yaml', 'flavor']),
      );
    });

    test('rejects DEBUG_LOG_DIR as a key, since it is computed per run', () {
      // The regression that keeps the transcript directory out of a static
      // file, where it would be wrong on every launch but the first.
      expect(
        () => _read('run:\n  debug_log_dir: test_logs/debug_output\n'),
        _schemaError(['debug_log_dir', 'carina.yaml']),
      );
    });

    test('rejects a string key holding a list', () {
      expect(
        () => _read('run:\n  flavor: [prod]\n'),
        _schemaError(['run.flavor', 'must be a string']),
      );
    });

    test('rejects a define file that is not a string', () {
      expect(
        () => _read('run:\n  dart_define_file: 3\n'),
        _schemaError(['run.dart_define_file', 'must be a string']),
      );
    });

    test('rejects a block that is not a mapping', () {
      expect(
        () => _read('run: prod\n'),
        _schemaError(['run', 'carina.yaml', 'is not a mapping']),
      );
    });

    test('names the file the block came from', () {
      expect(
        () => _read('run:\n  flavor: [prod]\n', path: 'app/carina.yaml'),
        _schemaError(['app/carina.yaml', 'run.flavor']),
      );
    });
  });
}
