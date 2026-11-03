import 'dart:io';

import 'package:carina_cli/src/sync/test_rig_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  const runner = '#!/bin/sh\nexec ./scripts/run_all_tests.sh\n';
  const suite = 'echo all tests\n';
  const target = TestRigTarget({
    'validate': runner,
    'scripts/run_all_tests.sh': suite,
  });

  group('TestRigTarget', () {
    test('is never gated on a platform', () {
      final app = copyAppTree();

      expect(target.id, 'scripts');
      expect(target.isPresent(app), isTrue);
    });

    test('writes a declared file the app does not have', () {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      final changes = target.apply(app, configOf(app));

      expect(changes, hasLength(2));
      expect(changes.first.path, app.validateRunner);
      expect(changes.first.before, isEmpty);
      expect(changes.first.after, runner);
      expect(changes.first.summary, contains('missing'));
    });

    test('leaves a byte-identical file alone', () {
      final app = copyAppTree();
      declareFacets(app, 'runners');
      File(app.validateRunner).writeAsStringSync(runner);

      final changes = target.apply(app, configOf(app));

      expect(changes.map((change) => change.path), [
        app.testRigFile('scripts/run_all_tests.sh'),
      ]);
    });

    test('carries the on-disk bytes of a file that differs', () {
      final app = copyAppTree();
      declareFacets(app, 'runners');
      File(app.validateRunner).writeAsStringSync('#!/bin/sh\nold\n');

      final change = target
          .apply(app, configOf(app))
          .firstWhere((change) => change.path == app.validateRunner);

      expect(change.before, '#!/bin/sh\nold\n');
      expect(change.after, runner);
      expect(change.summary, contains('differs'));
    });

    test('writes nothing when carina.yaml declares no scripts', () {
      final app = copyAppTree();

      expect(target.apply(app, configOf(app)), isEmpty);
    });

    test('marks the runner and the shell scripts executable', () {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      final changes = target.apply(app, configOf(app));

      expect(changes.every((change) => change.executable), isTrue);
    });

    test('apply touches no file', () {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      target.apply(app, configOf(app));

      expect(File(app.validateRunner).existsSync(), isFalse);
      expect(Directory(app.scriptsDir).existsSync(), isFalse);
    });
  });
}
