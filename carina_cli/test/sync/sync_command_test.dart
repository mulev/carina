import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('carina sync', () {
    test('rewrites a drifted tree and exits 0', () async {
      final app = copyAppTree();
      renameToKomiro(app);

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 0);
      expect(run.out, contains('pubspec.yaml'));
      expect(run.out, contains('linux/runner/my_application.cc'));
      expect(
        File(app.androidManifest).readAsStringSync(),
        contains('android:label="Komiro"'),
      );
    });

    test('a dry run over a drifted tree exits 1 and writes nothing', () async {
      final app = copyAppTree();
      renameToKomiro(app);
      final before = File(app.pubspec).readAsStringSync();

      final run = await runCarina(['sync', '--root', app.root, '--dry-run']);

      expect(run.code, 1);
      expect(run.out, contains('pubspec.yaml'));
      expect(File(app.pubspec).readAsStringSync(), before);
    });

    test('a dry run over a synced tree exits 0', () async {
      final app = copyAppTree();
      renameToKomiro(app);
      await runCarina(['sync', '--root', app.root]);

      final run = await runCarina(['sync', '--root', app.root, '--dry-run']);

      expect(run.code, 0);
      expect(run.out, contains('already in sync'));
    });

    test('reports stale artifacts, and omits them on request', () async {
      final app = copyAppTree();
      renameToKomiro(app);

      final withScan = await runCarina(['sync', '--root', app.root]);
      expect(withScan.out, contains('stale, sync reports these'));
      expect(withScan.out, contains('fablum.iml'));
      expect(withScan.code, 0);

      final without = await runCarina([
        'sync',
        '--root',
        app.root,
        '--no-stale-check',
      ]);
      expect(without.out, isNot(contains('fablum.iml')));
    });

    test(
      'a missing carina.yaml exits 2 naming the path it looked for',
      () async {
        final app = copyAppTree();
        File(app.carinaYaml).deleteSync();

        final run = await runCarina(['sync', '--root', app.root]);

        expect(run.code, 2);
        expect(run.out, contains(app.carinaYaml));
      },
    );

    test('a carina.yaml that does not parse exits 2', () async {
      final app = copyAppTree();
      editFile(app.carinaYaml, 'name: fablum', 'name: 9fablum');

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 2);
      expect(run.out, contains('app.name'));
    });

    test('a declared platform missing on disk exits 1', () async {
      final app = copyAppTree();
      renameToKomiro(app);
      Directory(app.platformDir('linux')).deleteSync(recursive: true);

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 1);
      expect(run.out, contains('linux'));
    });

    test('--help prints both flags', () async {
      final run = await runCarina(['sync', '--help']);

      expect(run.out, contains('--dry-run'));
      expect(run.out, contains('--[no-]stale-check'));
    });

    test('a dry run names the declared test rig and writes none', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      final run = await runCarina(['sync', '--root', app.root, '--dry-run']);

      expect(run.code, 1);
      expect(run.out, contains('validate'));
      expect(run.out, contains('scripts/run_all_tests.sh'));
      expect(File(app.validateRunner).existsSync(), isFalse);
      expect(Directory(app.scriptsDir).existsSync(), isFalse);
    });

    test('writes the declared test rig once, executable', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 0);
      expect(File(app.validateRunner).statSync().modeString(), contains('x'));
      expect(
        Directory(
          app.scriptsDir,
        ).listSync().map((entity) => p.basename(entity.path)).toSet(),
        {'run_all_tests.sh', 'selftest_all_tests_runner.sh', 'build_number.sh'},
      );

      final again = await runCarina(['sync', '--root', app.root]);

      expect(again.code, 0);
      expect(again.out, contains('already in sync'));
    });
  });
}
