import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'helpers/sample_app.dart';
import 'l10n/l10n_fixture.dart';

String _digestOf(TargetApp app) => sha256
    .convert(utf8.encode(File(app.carinaYaml).readAsStringSync()))
    .toString();

/// A directory holding stub `flutter`, `xcrun` and `emulator` executables,
/// placed ahead of the real ones on `PATH`.
///
/// The device listing is the one tool answer this scenario is about; the
/// other two are stubbed so a machine with Xcode and a machine without it
/// produce the same listing.
String _stubTools(String devicesJson) {
  final directory = Directory.systemTemp.createTempSync('carina_stub_tools_');
  addTearDown(() => directory.deleteSync(recursive: true));
  void write(String tool, String body) {
    final file = File(p.join(directory.path, tool))
      ..writeAsStringSync('#!/bin/sh\n$body\n');
    Process.runSync('chmod', ['+x', file.path]);
  }

  write('flutter', "cat <<'JSON'\n$devicesJson\nJSON");
  write('xcrun', 'echo \'{"devices":{}}\'');
  write('emulator', 'exit 1');
  return directory.path;
}

void main() {
  group('carina generate then carina doctor', () {
    test('generates a config the doctor then accepts', () async {
      final app = copySampleApp();

      final generate = await runCarina(['generate', '--root', app.root]);
      expect(generate.code, 0);
      expect(File(app.generatedConfig).existsSync(), isTrue);
      expect(
        File(app.generatedConfig).readAsStringSync(),
        contains('// Digest: sha256:${_digestOf(app)}'),
      );

      final doctor = await runCarina(['doctor', '--root', app.root]);
      expect(doctor.code, 0);
      expect(doctor.out, isNot(contains('✗')));
      expect(doctor.out, contains('no problems found'));
    });

    test('accepts a tree carina sync just wrote', () async {
      final app = copySampleApp();
      await runCarina(['generate', '--root', app.root]);

      final sync = await runCarina(['sync', '--root', app.root]);
      expect(sync.code, 0);
      expect(
        File(app.pubspec).readAsStringSync(),
        allOf(
          contains('flutter_launcher_icons:'),
          contains('flutter_native_splash:'),
        ),
        reason:
            'sync must project the blocks, or the doctor has nothing to '
            'contradict',
      );

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 0);
      expect(doctor.out, isNot(contains('✗')));
      // Every finding renders a fix: line, warnings included.
      expect(doctor.out, isNot(contains('fix:')));
      expect(doctor.out, contains('no problems found'));
    });

    test('prints the stale scan a tree still carries', () async {
      // The command boundary, not the check in isolation: every other doctor
      // case here runs over a tree with nothing stale, so unwiring
      // checkStaleIdentity from DoctorCommand would leave them all green.
      // The fixture's workflow names `epist`, the app's previous name, and
      // no writer owns that line.
      final app = copyAppTree();

      final doctor = await runCarina(['doctor', '--root', app.root]);

      // One assertion, glyph bound to the finding: a `! ` matched anywhere in
      // the buffer would also pass on an unrelated warning the fixture gains
      // later. The tree carries a real error too (it has no generated
      // config), so the exit code is 1 here and says nothing about this
      // finding.
      expect(doctor.out, contains('! .github/workflows/test.yml'));
      expect(doctor.out, contains('still names epist'));
    });

    test('doctor and sync --dry-run agree on one tree', () async {
      final app = copySampleApp();
      await runCarina(['generate', '--root', app.root]);
      expect((await runCarina(['sync', '--root', app.root])).code, 0);

      final dryRun = await runCarina(['sync', '--root', app.root, '--dry-run']);
      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(dryRun.code, 0, reason: dryRun.out);
      // The header SyncReport.render() emits only when the stale list is
      // non-empty, and the line it prints when nothing is left to write.
      expect(dryRun.out, isNot(contains('stale,')));
      expect(dryRun.out, contains('already in sync'));
      expect(doctor.code, 0, reason: doctor.out);
      expect(doctor.out, contains('no problems found'));
    });

    test('exits 1 on a native project that drifted', () async {
      final app = copySampleApp();
      await runCarina(['generate', '--root', app.root]);
      editFile(
        app.androidGradle,
        'applicationId = "dev.madbunnies.fablum"',
        'applicationId = "dev.madbunnies.fablum.beta"',
      );

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 1);
      expect('✗'.allMatches(doctor.out), hasLength(1));
      expect(doctor.out, contains('build.gradle.kts'));
      expect(doctor.out, contains('1 error, 0 warnings'));
    });

    test('reports a config left behind by an edited carina.yaml', () async {
      final app = copySampleApp();
      await runCarina(['generate', '--root', app.root]);
      editFile(app.carinaYaml, 'display_name: Fablum', 'display_name: Fab');

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 1);
      expect(doctor.out, contains('The generated config is stale'));
      expect(doctor.out, contains('fix: carina generate'));
    });

    test('says one thing when there is no carina.yaml at all', () async {
      final app = copySampleApp();
      File(app.carinaYaml).deleteSync();

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 1);
      expect(doctor.out, contains('no carina.yaml at ${app.root}'));
      expect(doctor.out, isNot(contains('✗')));
    });

    test('accepts a tests block an app declares', () async {
      final app = copySampleApp();
      File(app.carinaYaml).writeAsStringSync('''

tests:
  flavor: fixtures
  gradle_unit_task: ":app:testProdDebugUnitTest"
  integration_entrypoint: integration_test/all_tests.dart
  device_only: []
  exclude_tags: [capture]
  noise: '^(🐛|💡|⚠|\\[\\[|onPageChanged:)'
''', mode: FileMode.append);
      await runCarina(['generate', '--root', app.root]);

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 0, reason: doctor.out);
      expect(doctor.out, isNot(contains('✗')));
      expect(doctor.out, contains('no problems found'));
    });

    test('fails the command on an unknown key under tests', () async {
      final app = copySampleApp();
      File(app.carinaYaml).writeAsStringSync(
        '\ntests:\n  exclude_tag: [capture]\n',
        mode: FileMode.append,
      );

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 1);
      expect(doctor.out, contains('exclude_tag'));
      expect(doctor.out, contains('✗'));
    });

    test('generates the same bytes twice', () async {
      final app = copySampleApp();

      await runCarina(['generate', '--root', app.root]);
      final first = File(app.generatedConfig).readAsStringSync();
      await runCarina(['generate', '--root', app.root]);

      expect(File(app.generatedConfig).readAsStringSync(), first);
    });

    test('warns about a drifted runner and still exits 0', () async {
      final app = copySampleApp();
      declareFacets(app, 'runners');
      // generate after the edit, or the digest check reports a stale config
      // and the exit code stops being this case's subject.
      expect((await runCarina(['generate', '--root', app.root])).code, 0);
      expect((await runCarina(['sync', '--root', app.root])).code, 0);
      editFile(
        app.testRigFile('scripts/run_all_tests.sh'),
        '#!/usr/bin/env bash',
        '#!/bin/bash',
      );

      final doctor = await runCarina(['doctor', '--root', app.root]);

      expect(doctor.code, 0);
      expect(doctor.out, isNot(contains('✗')));
      expect(doctor.out, contains('scripts/run_all_tests.sh'));
      expect(doctor.out, contains('fix: carina sync'));
      expect(doctor.out, contains('0 errors, 1 warning'));
    });
  });

  group('carina l10n update twice', () {
    test('an update then the same update again changes nothing', () async {
      final app = appWithArbs();
      final arbs = ArbLayout.of(app).arbFiles();
      final payload = writePayload(app, {
        'de': {'commonError': 'Fehler'},
        'fr': {'commonError': 'Erreur'},
      });

      final first = await runCarina([
        'l10n',
        'update',
        '--root',
        app.root,
        payload,
      ]);
      expect(first.code, 0);
      final written = {
        for (final path in arbs) path: File(path).readAsStringSync(),
      };

      final second = await runCarina([
        'l10n',
        'update',
        '--root',
        app.root,
        payload,
      ]);

      expect(second.code, 0);
      expect(second.out, contains('Done — 0 added, 0 updated, 2 unchanged.'));
      written.forEach((path, bytes) {
        expect(File(path).readAsStringSync(), bytes);
      });

      final keys = writePayload(app, {
        'keys': ['commonError'],
      });
      final removed = await runCarina([
        'l10n',
        'update',
        '--delete',
        '--root',
        app.root,
        keys,
      ]);
      expect(removed.code, 0);
      expect(removed.out, contains('Done — 2 removed.'));

      final again = await runCarina([
        'l10n',
        'update',
        '--delete',
        '--root',
        app.root,
        keys,
      ]);
      expect(again.code, 0);
      expect(again.out, contains('Done — 0 removed.'));
    });
  });

  group('carina devices through the real executable', () {
    // `dart run bin/carina.dart` compiles the CLI before it runs it, and this
    // suite shares the machine with `carina_new_validates_test`, which builds
    // whole iOS apps. The 30-second default is a framework default, not a
    // budget anyone picked for a compile under that load.
    test(
      'lists what the toolchain reports, per declared platform',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final app = copySampleApp();
        final tools = _stubTools('''
[
  {"name": "Stub Phone", "id": "STUB-ANDROID", "isSupported": true,
   "targetPlatform": "android-arm64", "emulator": false},
  {"name": "Stub iPhone", "id": "STUB-IOS", "isSupported": true,
   "targetPlatform": "ios", "emulator": false},
  {"name": "Stub Desktop", "id": "macos", "isSupported": true,
   "targetPlatform": "darwin-arm64", "emulator": false}
]''');

        final run = await Process.run(
          Platform.resolvedExecutable,
          ['run', 'bin/carina.dart', 'devices', '--root', app.root],
          environment: {'PATH': '$tools:${Platform.environment['PATH']}'},
        );

        final out = '${run.stdout}${run.stderr}';
        expect(run.exitCode, 0, reason: out);
        expect(out, contains('→ Stub Phone • STUB-ANDROID • physical'));
        expect(out, contains('→ Stub iPhone • STUB-IOS • physical'));
        expect(out, isNot(contains('Stub Desktop')));
      },
    );
  });

  group('carina test unit through the real executable', () {
    // Same compile cost as the group above, under the same load.
    test(
      'the parent, the subcommand and the global options compose',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final run = await Process.run(Platform.resolvedExecutable, [
          'run',
          'bin/carina.dart',
          'test',
          'unit',
          '--help',
        ]);

        final out = '${run.stdout}${run.stderr}';
        expect(run.exitCode, 0, reason: out);
        expect(out, contains('Usage: carina test unit'));
        expect(out, contains('--verbose'));
        expect(out, contains('--coverage'));
        expect(out, contains('Run "carina help" to see global options.'));
      },
    );
  });
}
