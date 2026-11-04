import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/sync/toolchain_target.dart';
import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../helpers/sample_app.dart';

/// The checked-in fixture step, which already reads the pin.
const _readsTheFile =
    '      - uses: subosito/flutter-action@v2\n'
    '        with:\n'
    '          flutter-version-file: .fvmrc\n'
    '          cache: true\n';

/// The same step as a consumer that has not been synced carries it: a version
/// literal, a channel beside it, and a cache setting that is the repo's own.
const _carriesLiterals =
    '      # Setup Flutter — pinned by carina\n'
    '      - uses: subosito/flutter-action@v2\n'
    '        with:\n'
    "          flutter-version: '3.38.9'\n"
    "          channel: 'stable'\n"
    '          cache: true\n';

/// Every line that is not one of the two keys this writer removes.
///
/// Comparing these before and after proves the rest of the file — comments,
/// unrelated jobs, key order — came through the write byte for byte.
List<String> _untouchedLines(String source) => [
  for (final line in source.split('\n'))
    if (!line.trimLeft().startsWith('flutter-version') &&
        !line.trimLeft().startsWith('channel:'))
      line,
];

void main() {
  group('ToolchainTarget', () {
    const target = ToolchainTarget();

    test('runs against every app, because every app has a Flutter SDK', () {
      final app = copyAppTree();

      expect(target.id, 'toolchain');
      expect(target.isPresent(app), isTrue);
      Directory(p.join(app.root, '.github')).deleteSync(recursive: true);
      File(app.fvmrc).deleteSync();
      expect(target.isPresent(app), isTrue);
    });

    test('writes the pin an app does not have', () {
      final app = copyAppTree();
      File(app.fvmrc).deleteSync();

      applyChanges(target.apply(app, configOf(app)));

      final source = File(app.fvmrc).readAsStringSync();
      expect(jsonDecode(source), {'flutter': SupportedToolchain.flutter});
      expect(source, endsWith('\n'));
    });

    test('corrects a pin that names another version', () {
      final app = copyAppTree();
      File(app.fvmrc).writeAsStringSync('{"flutter": "3.38.9"}');

      final changes = target.apply(app, configOf(app));
      applyChanges(changes);

      expect(changes.single.path, app.fvmrc);
      expect(changes.single.summary, 'flutter');
      expect(jsonDecode(File(app.fvmrc).readAsStringSync()), {
        'flutter': SupportedToolchain.flutter,
      });
    });

    test('keeps the rest of a consumer .fvmrc when it corrects the pin', () {
      final app = copyAppTree();
      File(app.fvmrc).writeAsStringSync(
        '{\n'
        '  "flutter": "3.38.9",\n'
        '  "flavors": {"prod": "3.38.9"},\n'
        '  "cachePath": ".fvm_cache",\n'
        '  "updateVscodeSettings": false\n'
        '}\n',
      );

      applyChanges(target.apply(app, configOf(app)));

      expect(jsonDecode(File(app.fvmrc).readAsStringSync()), {
        'flutter': SupportedToolchain.flutter,
        'flavors': {'prod': '3.38.9'},
        'cachePath': '.fvm_cache',
        'updateVscodeSettings': false,
      });
    });

    test('leaves a pin fvm wrote in fvm formatting alone', () {
      final app = copyAppTree();
      // What `fvm use` writes: two-space JSON and no trailing newline.
      // Comparing bytes instead of the parsed pin has the two tools revert
      // each other on every run.
      File(app.fvmrc).writeAsStringSync(
        '{\n'
        '  "flutter": "${SupportedToolchain.flutter}",\n'
        '  "flavors": {}\n'
        '}',
      );

      expect(target.apply(app, configOf(app)), isEmpty);
    });

    test('repairs an .fvmrc that is not JSON at all', () {
      final app = copyAppTree();
      File(app.fvmrc).writeAsStringSync('not json');

      applyChanges(target.apply(app, configOf(app)));

      expect(jsonDecode(File(app.fvmrc).readAsStringSync()), {
        'flutter': SupportedToolchain.flutter,
      });
    });

    test('points a CI step at the version file and drops the stale copies', () {
      final app = copyAppTree();
      final workflow = app.workflowFiles.single;
      editFile(workflow, _readsTheFile, _carriesLiterals);
      editFile(
        workflow,
        'fail_ci_if_error: false',
        'fail_ci_if_error: false  # failures here are the upload, not the app',
      );
      final before = File(workflow).readAsStringSync();

      applyChanges(target.apply(app, configOf(app)));

      final after = File(workflow).readAsStringSync();
      final step =
          ((loadYaml(after) as YamlMap)['jobs'] as YamlMap)['test']['steps'][1]
              as YamlMap;
      expect(step['with'], {'cache': true, 'flutter-version-file': '.fvmrc'});
      expect((step['with'] as YamlMap).keys.toList(), [
        'cache',
        'flutter-version-file',
      ]);
      expect(after, contains('      # Setup Flutter — pinned by carina\n'));
      expect(after, contains('failures here are the upload, not the app'));
      expect(_untouchedLines(after), _untouchedLines(before));
    });

    test('leaves a step that already reads the version file alone', () {
      final app = copyAppTree();

      expect(target.apply(app, configOf(app)), isEmpty);
    });

    test('gives a step with no with block one', () {
      final app = copyAppTree();
      final workflow = app.workflowFiles.single;
      editFile(
        workflow,
        _readsTheFile,
        '      - uses: subosito/flutter-action@v2\n',
      );

      applyChanges(target.apply(app, configOf(app)));

      final step =
          ((loadYaml(File(workflow).readAsStringSync()) as YamlMap)['jobs']
                  as YamlMap)['test']['steps'][1]
              as YamlMap;
      expect(step['with'], {'flutter-version-file': '.fvmrc'});
    });

    test('writes the pin in a repo that has no CI at all', () {
      final app = copyAppTree();
      Directory(p.join(app.root, '.github')).deleteSync(recursive: true);
      File(app.fvmrc).writeAsStringSync('{"flutter": "3.38.9"}');

      final changes = target.apply(app, configOf(app));

      expect(changes.map((change) => change.path), [app.fvmrc]);
    });

    test('leaves a workflow it cannot walk to the app that owns it', () {
      final app = copyAppTree();
      final workflows = p.join(app.root, '.github', 'workflows');
      File(p.join(workflows, 'broken.yml')).writeAsStringSync(': : :');
      File(p.join(workflows, 'scalar.yml')).writeAsStringSync('a string');
      File(
        p.join(workflows, 'composite.yaml'),
      ).writeAsStringSync('runs:\n  using: composite\n');
      File(
        p.join(workflows, 'scalar_job.yaml'),
      ).writeAsStringSync('jobs:\n  build: "x"\n');

      expect(target.apply(app, configOf(app)), isEmpty);
    });

    test('a second run produces no writes', () {
      final app = copyAppTree();
      File(app.fvmrc).deleteSync();
      editFile(app.workflowFiles.single, _readsTheFile, _carriesLiterals);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)), isEmpty);
    });
  });
}
