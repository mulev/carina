import 'dart:io';

import 'package:carina_cli/src/sync/test_rig_templates.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/render_brick.dart';
import '../helpers/sample_app.dart';

/// A brick-relative path with its mustache section tags removed, which is how
/// a conditional template's file name matches the name it renders to.
final _sectionTag = RegExp(r'\{\{[#/^][^}]*\}\}');

/// Every mustache name a template interpolates, from contents or path.
final _mustacheName = RegExp(r'\{\{\{?[#/^]?\s*([A-Za-z0-9_]+)\s*\}?\}\}');

String _withoutTags(String path) => path.replaceAll(_sectionTag, '');

void main() {
  group('renderTestRigFiles', () {
    test('scripts: [runners] renders exactly the four runner files', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      final rendered = await renderTestRigFiles(configOf(app));

      expect(rendered.keys.toSet(), {
        'validate',
        'scripts/run_all_tests.sh',
        'scripts/selftest_all_tests_runner.sh',
        'scripts/build_number.sh',
      });
    });

    test('substitutes the identity and leaves no tag behind', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      final rendered = await renderTestRigFiles(configOf(app));

      expect(rendered['scripts/run_all_tests.sh'], contains('Fablum'));
      expect(rendered['scripts/run_all_tests.sh'], isNot(contains('{{')));
      expect(rendered['validate'], isNot(contains('{{')));
    });

    test('scripts: [runners, integration] adds the integration pair', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners, integration');

      final rendered = await renderTestRigFiles(configOf(app));

      expect(rendered.keys.toSet(), {
        'validate',
        'scripts/run_all_tests.sh',
        'scripts/selftest_all_tests_runner.sh',
        'scripts/build_number.sh',
        'scripts/run_integration_tests.sh',
        'scripts/selftest_integration_runner.sh',
      });
      expect(
        rendered['scripts/run_all_tests.sh'],
        contains('run_integration_tests.sh'),
      );
    });

    test('a config with no scripts key renders nothing', () async {
      final app = copyAppTree();

      expect(await renderTestRigFiles(configOf(app)), isEmpty);
    });
  });

  group('ownedTestRigPaths', () {
    test('is empty without a scripts key and facet-ordered with one', () {
      final app = copyAppTree();
      expect(ownedTestRigPaths(configOf(app)), isEmpty);

      declareFacets(app, 'integration, runners');

      expect(ownedTestRigPaths(configOf(app)), [
        'validate',
        'scripts/run_all_tests.sh',
        'scripts/selftest_all_tests_runner.sh',
        'scripts/build_number.sh',
        'scripts/run_integration_tests.sh',
        'scripts/selftest_integration_runner.sh',
      ]);
    });
  });

  group('executableTestRigFile', () {
    test('covers the runner and every shell script', () {
      expect(executableTestRigFile('validate'), isTrue);
      expect(executableTestRigFile('scripts/run_all_tests.sh'), isTrue);
      expect(executableTestRigFile('validators.conf'), isFalse);
    });
  });

  group('testRigFacets', () {
    test('the native facet carries both runner scripts, executable', () {
      for (final script in const [
        'scripts/run_native_unit_tests.sh',
        'scripts/selftest_native_runner.sh',
      ]) {
        expect(testRigFacets['native'], contains(script));
        expect(executableTestRigFile(script), isTrue, reason: script);
      }
    });

    test('the runners facet carries the orchestrator selftest', () {
      const selftest = 'scripts/selftest_all_tests_runner.sh';

      expect(testRigFacets['runners'], contains(selftest));
      expect(executableTestRigFile(selftest), isTrue);
    });

    test('names only files the brick ships', () {
      final shipped = {
        for (final entity in Directory(
          p.join(brickDirectory.path, '__brick__'),
        ).listSync(recursive: true))
          if (entity is File)
            _withoutTags(
              p.posix.joinAll(
                p.split(
                  p.relative(
                    entity.path,
                    from: p.join(brickDirectory.path, '__brick__'),
                  ),
                ),
              ),
            ),
      };

      for (final paths in testRigFacets.values) {
        for (final path in paths) {
          expect(shipped, contains(path), reason: 'brick ships no $path');
        }
      }
    });

    test('every tag an owned template reads is a supplied variable', () {
      final app = copyAppTree();
      declareFacets(app, 'runners, integration');
      final supplied = testRigVariables(configOf(app)).keys.toSet();
      final owned = {for (final paths in testRigFacets.values) ...paths};
      final brick = Directory(p.join(brickDirectory.path, '__brick__'));

      var checked = 0;
      for (final entity in brick.listSync(recursive: true)) {
        if (entity is! File) continue;
        final relative = p.posix.joinAll(
          p.split(p.relative(entity.path, from: brick.path)),
        );
        if (!owned.contains(_withoutTags(relative))) continue;
        checked++;
        final source = '$relative\n${entity.readAsStringSync()}';
        for (final match in _mustacheName.allMatches(source)) {
          expect(
            supplied,
            contains(match.group(1)),
            reason: '$relative interpolates ${match.group(1)}',
          );
        }
      }
      expect(checked, owned.length);
    });
  });
}
