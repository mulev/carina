import 'dart:io';

import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/doctor/wiring_checks.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

CarinaYaml _yamlOf(TargetApp app) => CarinaYaml.parse(
  File(app.carinaYaml).readAsStringSync(),
  path: app.carinaYaml,
);

Future<TargetApp> _generatedSampleApp() async {
  final app = copySampleApp();
  await CarinaCommandRunner().run(['generate', '--root', app.root]);
  return app;
}

void main() {
  group('checkWiring', () {
    test('reports nothing on a generated, fully wired app', () async {
      final app = await _generatedSampleApp();

      expect(checkWiring(_yamlOf(app), app), isEmpty);
    });

    test('reports a missing generated config', () {
      final app = copySampleApp();

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.fix, 'carina generate');
      expect(findings.single.detail, contains('lib/carina.g.dart'));
    });

    test('reports a generated config whose digest is stale', () async {
      final app = await _generatedSampleApp();
      editFile(app.carinaYaml, 'display_name: Fablum', 'display_name: Fab');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.fix, 'carina generate');
      expect(findings.single.title, contains('stale'));
    });

    test('reports a subsystem whose dependency is missing', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  sensors_plus: ^7.0.0\n', '');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('debug'));
      expect(findings.single.fix, 'flutter pub add sensors_plus');
    });

    test('reports a missing monetization dependency', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  in_app_purchase: ^3.3.0\n', '');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.fix, 'flutter pub add in_app_purchase');
    });

    test('reports a localization delegate the app never wires', () async {
      final app = await _generatedSampleApp();
      editFile(
        '${app.libDir}/main.dart',
        'CarinaLocalizations.delegate',
        'AppLocalizations.delegate',
      );

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('CarinaLocalizations.delegate'));
    });

    test('reports flutter: generate turned off', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  generate: true', '  generate: false');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('generate: true'));
    });

    test('warns, rather than errors, about a leftover splash block', () async {
      final app = await _generatedSampleApp();
      File(app.pubspec).writeAsStringSync(
        '${File(app.pubspec).readAsStringSync()}\n'
        'flutter_native_splash:\n'
        '  color: "#FFFFFF"\n',
      );

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.severity.name, 'warning');
      expect(findings.single.title, contains('flutter_native_splash'));
    });

    test('checks no dependency when every subsystem is off', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  sensors_plus: ^7.0.0\n', '');
      editFile(app.carinaYaml, ': true', ': false');

      final findings = checkWiring(_yamlOf(app), app);

      expect(
        findings.where((f) => f.fix.startsWith('flutter pub add')),
        isEmpty,
      );
    });
  });
}
