import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/sync/sync_report.dart';
import 'package:carina_cli/src/sync/test_rig_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

/// Where the native facet's files land in an app: two test sources, the
/// runner that drives them, and the runner's own contract check.
const _swift = 'ios/RunnerTests/RunnerTests.swift';
const _kotlin = 'android/app/src/test/kotlin/MainActivityTest.kt';
const _runner = 'scripts/run_native_unit_tests.sh';
const _selftest = 'scripts/selftest_native_runner.sh';

/// The rendered test-rig writes for [app], as the sync command makes them.
Future<List<SyncChange>> nativeChanges(TargetApp app) async {
  final config = configOf(app);
  return (await TestRigTarget.render(config)).apply(app, config);
}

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

  group('the native facet', () {
    test(
      'writes both sources, both scripts and the JUnit dependency',
      () async {
        final app = copySampleApp();
        declareFacets(app, 'native');

        final changes = await nativeChanges(app);

        expect(changes.map((change) => change.path), [
          app.testRigFile(_swift),
          app.testRigFile(_kotlin),
          app.testRigFile(_runner),
          app.testRigFile(_selftest),
          app.androidGradle,
        ]);
        expect(
          changes.last.after,
          contains('testImplementation("junit:junit:4.13.2")'),
        );
        expect(changes.last.before, isNotEmpty);
        expect(
          changes.where((change) => change.executable).map((c) => c.path),
          [app.testRigFile(_runner), app.testRigFile(_selftest)],
        );
      },
    );

    test('writes nothing on a second sync', () async {
      final app = copySampleApp();
      declareFacets(app, 'native');

      applyChanges(await nativeChanges(app));

      expect(
        (await nativeChanges(app)).where((change) => change.isWrite),
        isEmpty,
      );
    });

    test('is not written for an app declaring only runners', () async {
      final app = copySampleApp();
      declareFacets(app, 'runners');

      final paths = (await nativeChanges(app)).map((c) => c.path);

      expect(paths, isNot(contains(app.testRigFile(_swift))));
      expect(paths, isNot(contains(app.testRigFile(_kotlin))));
      expect(paths, isNot(contains(app.androidGradle)));
    });

    test('an iOS-only app gets the Swift source and no Kotlin one', () async {
      final app = copySampleApp();
      declareFacets(app, 'native');
      editFile(app.carinaYaml, 'platforms: [ios, android]', 'platforms: [ios]');

      expect((await nativeChanges(app)).map((change) => change.path), [
        app.testRigFile(_swift),
        app.testRigFile(_runner),
        app.testRigFile(_selftest),
      ]);
    });

    test(
      'an Android-only app gets the Kotlin source and no Swift one',
      () async {
        final app = copySampleApp();
        declareFacets(app, 'native');
        editFile(
          app.carinaYaml,
          'platforms: [ios, android]',
          'platforms: [android]',
        );

        expect((await nativeChanges(app)).map((change) => change.path), [
          app.testRigFile(_kotlin),
          app.testRigFile(_runner),
          app.testRigFile(_selftest),
          app.androidGradle,
        ]);
      },
    );
  });
}
