import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

/// Every file in the tree, by path relative to the root, with its digest.
///
/// The same oracle `sync_integration_test.dart` uses for "run 2 wrote
/// nothing", copied in shape rather than imported: a three-line map
/// comprehension shared across two suites is a helper nobody needs.
Map<String, String> _digests(TargetApp app) => {
  for (final entity in Directory(app.root).listSync(recursive: true))
    if (entity is File)
      p.relative(entity.path, from: app.root): sha256
          .convert(entity.readAsBytesSync())
          .toString(),
};

/// A path inside [app], stated positionally so the case catches the resolver
/// getting it wrong.
String _at(TargetApp app, List<String> parts) =>
    p.join(app.root, p.joinAll(parts));

/// Clears the identity leftover the fixture ships on purpose.
///
/// `carina.yaml` declares `previous_names: [epist]` and the workflow still
/// uploads coverage under `flags: epist`, which is what makes the fixture a
/// regression oracle for the stale scan. The doctor reports it, rightly —
/// these cases are about the rig, so they start from a tree with nothing
/// else to say.
void _clearDeclaredLeftover(TargetApp app) => editFile(
  _at(app, ['.github', 'workflows', 'test.yml']),
  'flags: epist',
  'flags: fablum',
);

void main() {
  group('an existing app adopts the test rig', () {
    test('sync writes the runners, executable, naming the app', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 0);
      for (final relative in [
        ['validate'],
        ['scripts', 'run_all_tests.sh'],
        ['scripts', 'build_number.sh'],
      ]) {
        final file = File(_at(app, relative));
        expect(file.existsSync(), isTrue, reason: relative.join('/'));
        expect(
          file.statSync().modeString(),
          contains('x'),
          reason: '${relative.join('/')} is not executable',
        );
      }
      expect(
        File(_at(app, ['scripts', 'run_all_tests.sh'])).readAsStringSync(),
        contains('Fablum'),
        reason: 'the runner renders {{{display_name}}} from carina.yaml',
      );
    });

    test('sync never writes validators.conf', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners');

      await runCarina(['sync', '--root', app.root]);

      expect(
        File(_at(app, ['validators.conf'])).existsSync(),
        isFalse,
        reason:
            "validators.conf is the repo's own file; carina places the "
            'runner it calls, never the rows that decide when it runs',
      );
    });

    test('the doctor is clean on the tree sync just wrote', () async {
      final app = copyAppTree();
      _clearDeclaredLeftover(app);
      declareFacets(app, 'runners');
      await runCarina(['generate', '--root', app.root]);
      await runCarina(['sync', '--root', app.root]);

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 0);
      expect(doctor.out, contains('no problems found'));
      // Every finding renders a fix: line, warnings included.
      expect(doctor.out, isNot(contains('fix:')));
    });

    test('a second sync writes nothing', () async {
      final app = copyAppTree();
      declareFacets(app, 'runners');
      final pristine = _digests(app);

      await runCarina(['sync', '--root', app.root]);
      final afterFirst = _digests(app);
      final second = await runCarina(['sync', '--root', app.root]);

      expect(
        afterFirst,
        isNot(pristine),
        reason: 'run 1 must change the tree, or idempotency proves nothing',
      );
      expect(_digests(app), afterFirst);
      expect(second.code, 0);
    });

    test('an edited runner is one warning, and sync restores it', () async {
      final app = copyAppTree();
      _clearDeclaredLeftover(app);
      declareFacets(app, 'runners');
      await runCarina(['generate', '--root', app.root]);
      await runCarina(['sync', '--root', app.root]);
      final runner = File(_at(app, ['scripts', 'run_all_tests.sh']));
      final rendered = runner.readAsStringSync();
      runner.writeAsStringSync('\n# local tweak\n', mode: FileMode.append);

      final drifted = await runCarina(['doctor', '--root', app.root]);

      expect(drifted.code, 0, reason: 'drift is a warning, not an error');
      expect('!'.allMatches(drifted.out), hasLength(1));
      expect(drifted.out, contains('scripts/run_all_tests.sh'));
      expect(drifted.out, contains('fix: carina sync'));

      final repair = await runCarina(['sync', '--root', app.root]);

      expect(repair.code, 0);
      expect(runner.readAsStringSync(), rendered);
      final healed = await runCarina(['doctor', '--root', app.root]);
      expect(healed.code, 0);
      expect(healed.out, contains('no problems found'));
    });

    test('no scripts: key means no test-rig file is written', () async {
      final app = copyAppTree();

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 0);
      expect(Directory(_at(app, ['scripts'])).existsSync(), isFalse);
      expect(File(_at(app, ['validate'])).existsSync(), isFalse);
      expect(File(_at(app, ['validators.conf'])).existsSync(), isFalse);
    });

    test(
      'the native facet lands the sources and leaves gradle alone',
      () async {
        final app = copyAppTree();
        declareFacets(app, 'runners, native');
        final gradle = File(_at(app, ['android', 'app', 'build.gradle.kts']));

        await runCarina(['sync', '--root', app.root]);

        expect(
          File(
            _at(app, ['ios', 'RunnerTests', 'RunnerTests.swift']),
          ).existsSync(),
          isTrue,
        );
        final kotlinTest = File(
          _at(app, [
            'android',
            'app',
            'src',
            'test',
            'kotlin',
            'dev',
            'madbunnies',
            'fablum',
            'MainActivityTest.kt',
          ]),
        );
        expect(kotlinTest.existsSync(), isTrue);
        expect(kotlinTest.readAsStringSync(), isNotEmpty);
        expect(
          File(
            _at(app, ['scripts', 'run_native_unit_tests.sh']),
          ).statSync().modeString(),
          contains('x'),
        );

        final source = gradle.readAsStringSync();
        expect('dependencies {'.allMatches(source), hasLength(1));
        expect(
          'testImplementation("junit:junit:'.allMatches(source),
          hasLength(1),
          reason: 'the fixture already declares junit — the writer must see it',
        );

        final afterFirst = _digests(app);
        await runCarina(['sync', '--root', app.root]);
        expect(_digests(app), afterFirst);
      },
    );

    test('a renamed app keeps the junit line the native facet needs', () async {
      final app = copyAppTree();
      renameToKomiro(app);
      declareFacets(app, 'runners, native');
      final gradle = File(_at(app, ['android', 'app', 'build.gradle.kts']));
      editFile(
        gradle.path,
        '    testImplementation("junit:junit:4.13.2")\n',
        '',
      );

      final first = await runCarina(['sync', '--root', app.root]);

      expect(first.code, 0);
      final source = gradle.readAsStringSync();
      expect(
        source,
        contains('junit:junit'),
        reason: 'the identity rewrite must not drop the test dependency',
      );
      expect(source, contains('applicationId = "dev.madbunnies.komiro"'));

      final afterFirst = _digests(app);
      final second = await runCarina(['sync', '--root', app.root]);

      expect(second.code, 0);
      expect(_digests(app), afterFirst);
    });
  });
}
