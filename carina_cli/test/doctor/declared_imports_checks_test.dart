import 'dart:io';

import 'package:carina_cli/src/doctor/declared_imports_checks.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../helpers/sample_app.dart';

/// Wires [package] into the app's own source, the way an app reaches an
/// adapter: one import at the top of `main.dart`.
void _import(TargetApp app, String package) {
  final main = File('${app.libDir}/main.dart');
  main.writeAsStringSync(
    "import 'package:$package/$package.dart';\n${main.readAsStringSync()}",
  );
}

/// Drops [package] from the app's `dependencies:`.
void _undeclare(TargetApp app, String package, [String version = '^0.1.0']) =>
    editFile(app.pubspec, '  $package: $version\n', '');

void main() {
  group('checkDeclaredImports', () {
    for (final package in ['carina_firebase', 'carina_iap']) {
      test('$package imported but not declared is an error', () {
        final app = copySampleApp();
        _undeclare(app, package);
        _import(app, package);

        final findings = checkDeclaredImports(app);

        expect(findings, hasLength(1));
        expect(findings.single.title, contains(package));
        expect(findings.single.detail, contains('package:$package/'));
        expect(findings.single.fix, 'flutter pub add $package');
      });

      test('$package imported and declared is silent', () {
        final app = copySampleApp();
        _import(app, package);

        expect(checkDeclaredImports(app), isEmpty);
      });

      test('$package neither imported nor declared is silent', () {
        final app = copySampleApp();
        _undeclare(app, package);

        expect(checkDeclaredImports(app), isEmpty);
      });
    }

    test('a commented-out import is not an import', () {
      final app = copySampleApp();
      _undeclare(app, 'carina_iap');
      final main = File('${app.libDir}/main.dart');
      main.writeAsStringSync(
        '/// Example, for when this app starts selling:\n'
        "/// import 'package:carina_iap/carina_iap.dart';\n"
        "// import 'package:carina_iap/carina_iap.dart';\n"
        "const note = 'package:carina_iap/carina_iap.dart';\n"
        '${main.readAsStringSync()}',
      );

      expect(checkDeclaredImports(app), isEmpty);
    });

    test('a dev_dependency counts as declared', () {
      final app = copySampleApp();
      _undeclare(app, 'carina_firebase');
      editFile(
        app.pubspec,
        'dev_dependencies:\n',
        'dev_dependencies:\n  carina_firebase: ^0.1.0\n',
      );
      _import(app, 'carina_firebase');

      expect(checkDeclaredImports(app), isEmpty);
    });

    test('a dependency_overrides entry counts as declared', () {
      final app = copySampleApp();
      _undeclare(app, 'carina_firebase');
      File(app.pubspec).writeAsStringSync(
        '${File(app.pubspec).readAsStringSync()}\n'
        'dependency_overrides:\n'
        '  carina_firebase:\n'
        '    path: ../carina_firebase\n',
      );
      _import(app, 'carina_firebase');

      expect(checkDeclaredImports(app), isEmpty);
    });

    test('an app with no lib directory reports nothing', () {
      final app = copySampleApp();
      Directory(app.libDir).deleteSync(recursive: true);

      expect(checkDeclaredImports(app), isEmpty);
    });

    test('a package outside the adapter set is reported too', () {
      final app = copySampleApp();
      _undeclare(app, 'sqflite', '^2.3.0');
      _import(app, 'sqflite');

      final findings = checkDeclaredImports(app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('sqflite'));
      expect(findings.single.fix, 'flutter pub add sqflite');
    });

    test('the app importing itself is not a finding', () {
      final app = copySampleApp();
      // Read the fixture's own name rather than guessing it, and read it
      // through yaml rather than through declaredName — a case that pins a
      // reader must not be written in terms of that reader.
      final own =
          (loadYaml(File(app.pubspec).readAsStringSync()) as YamlMap)['name']
              as String;
      _import(app, own);

      expect(checkDeclaredImports(app), isEmpty);
    });

    test('an sdk dependency counts as declared', () {
      final app = copySampleApp();
      final main = File('${app.libDir}/main.dart');
      main.writeAsStringSync(
        "import 'package:flutter/material.dart';\n${main.readAsStringSync()}",
      );

      expect(checkDeclaredImports(app), isEmpty);
    });

    test('two undeclared imports are reported in sorted order', () {
      final app = copySampleApp();
      for (final package in ['carina_iap', 'carina_firebase']) {
        _undeclare(app, package);
        _import(app, package);
      }

      expect(checkDeclaredImports(app).map((f) => f.title), [
        contains('carina_firebase'),
        contains('carina_iap'),
      ]);
    });

    /// Regression: the first reader matched `import`, whitespace, then one
    /// quoted URI, and stopped. Every form below is valid Dart the check was
    /// blind to — and a miss is silent, because nothing else checks an app's
    /// pubspec for a package its own code imports.
    group('directive forms the first reader missed', () {
      /// Replaces `main.dart` with [source], the only file under `lib/`.
      void writeMain(TargetApp app, String source) =>
          File('${app.libDir}/main.dart').writeAsStringSync(source);

      test('a configuration URI names both halves of a platform choice', () {
        final app = copySampleApp();
        _undeclare(app, 'sqflite', '^2.3.0');
        writeMain(
          app,
          "import 'package:sqflite_common/sqlite_api.dart'\n"
          "    if (dart.library.io) 'package:sqflite/sqflite.dart';\n",
        );

        expect(checkDeclaredImports(app).map((f) => f.title), [
          contains('sqflite'),
          contains('sqflite_common'),
        ]);
      });

      test('a directive with no space after the keyword counts', () {
        final app = copySampleApp();
        _undeclare(app, 'carina_iap');
        writeMain(app, "import'package:carina_iap/carina_iap.dart';\n");

        expect(checkDeclaredImports(app).single.title, contains('carina_iap'));
      });

      test('a directive whose URI sits on the next line counts', () {
        final app = copySampleApp();
        _undeclare(app, 'carina_iap');
        writeMain(app, "export\n    'package:carina_iap/carina_iap.dart';\n");

        expect(checkDeclaredImports(app).single.title, contains('carina_iap'));
      });

      test('an import inside a block comment is not an import', () {
        final app = copySampleApp();
        _undeclare(app, 'carina_iap');
        writeMain(
          app,
          '/*\n'
          "import 'package:carina_iap/carina_iap.dart';\n"
          '*/\n',
        );

        expect(checkDeclaredImports(app), isEmpty);
      });
    });
  });
}
