import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import 'helpers/sample_app.dart';

String _digestOf(TargetApp app) => sha256
    .convert(utf8.encode(File(app.carinaYaml).readAsStringSync()))
    .toString();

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

    test('generates the same bytes twice', () async {
      final app = copySampleApp();

      await runCarina(['generate', '--root', app.root]);
      final first = File(app.generatedConfig).readAsStringSync();
      await runCarina(['generate', '--root', app.root]);

      expect(File(app.generatedConfig).readAsStringSync(), first);
    });
  });
}
