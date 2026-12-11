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

    test('reports a pubspec with no flutter_localizations', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  flutter_localizations:\n    sdk: flutter\n', '');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('flutter_localizations'));
      expect(findings.single.fix, contains('sdk: flutter'));
    });

    test('reports a pubspec with no intl', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  intl: any\n', '');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.fix, 'flutter pub add intl');
    });

    test('says nothing about an app that writes its own store', () async {
      // `PurchaseStore` is a seam carina publishes in its own types, and an
      // app on a store `carina_iap` does not cover implements it directly.
      // Demanding the package would make that supported path an error.
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  carina_iap: ^0.1.0\n', '');

      expect(checkWiring(_yamlOf(app), app), isEmpty);
    });

    test('reports a localization delegate the app never wires', () async {
      final app = await _generatedSampleApp();
      editFile(
        '${app.libDir}/main.dart',
        'CarinaLocalizations.localizationsDelegates',
        'AppLocalizations.localizationsDelegates',
      );

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('CarinaLocalizations'));
    });

    test('accepts the delegate bundle carina new writes', () async {
      // Regression: the check grepped for `CarinaLocalizations.delegate`, a
      // spelling neither the brick nor the example uses, so doctor failed on
      // a correctly wired app — including the one `carina new` had just made.
      final app = await _generatedSampleApp();

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, isEmpty);
    });

    test('reports flutter: generate turned off', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  generate: true', '  generate: false');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('generate: true'));
    });

    test('warns, rather than errors, about a block that drifted', () async {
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
      expect(findings.single.fix, 'carina sync');
    });

    test('accepts the icon and splash blocks carina sync wrote', () async {
      final app = await _generatedSampleApp();

      final sync = await runCarina(['sync', '--root', app.root]);

      expect(sync.code, 0);
      expect(
        File(app.pubspec).readAsStringSync(),
        allOf(
          contains('flutter_launcher_icons:'),
          contains('flutter_native_splash:'),
        ),
      );
      expect(checkWiring(_yamlOf(app), app), isEmpty);
    });

    test('says nothing about a block carina.yaml does not declare', () async {
      final app = copySampleApp();
      final source = File(app.carinaYaml).readAsStringSync();
      File(app.carinaYaml).writeAsStringSync(
        source.replaceRange(
          source.indexOf('\nicons:'),
          source.indexOf('\nsplash:'),
          '\nicons: {}\n',
        ),
      );
      await CarinaCommandRunner().run(['generate', '--root', app.root]);
      File(app.pubspec).writeAsStringSync(
        '${File(app.pubspec).readAsStringSync()}\n'
        'flutter_launcher_icons:\n'
        '  image_path: "assets/logo.png"\n',
      );

      expect(checkWiring(_yamlOf(app), app), isEmpty);
    });

    test('says nothing about gen-l10n packages when l10n is off', () async {
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  intl: any\n', '');
      editFile(app.carinaYaml, ': true', ': false');

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings.where((f) => f.fix.contains('intl')), isEmpty);
    });

    test('leaves an imported gen-l10n package to the import check', () async {
      // Once gen-l10n has run, lib/l10n/app_localizations.dart imports intl
      // and checkDeclaredImports reports an undeclared one with the same fix
      // line. Reporting it here too printed the finding twice.
      final app = await _generatedSampleApp();
      editFile(app.pubspec, '  intl: any\n', '');
      File(
        '${app.libDir}/app_localizations.dart',
      ).writeAsStringSync("import 'package:intl/intl.dart';\n");

      final findings = checkWiring(_yamlOf(app), app);

      expect(findings.where((f) => f.fix.contains('intl')), isEmpty);
    });
  });
}
