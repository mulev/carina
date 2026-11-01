import 'dart:io';

import 'package:carina_cli/src/doctor/adapter_package_checks.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:test/test.dart';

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
void _undeclare(TargetApp app, String package) =>
    editFile(app.pubspec, '  $package: ^0.1.0\n', '');

void main() {
  group('checkAdapterPackages', () {
    for (final package in ['carina_firebase', 'carina_iap']) {
      test('$package imported but not declared is an error', () {
        final app = copySampleApp();
        _undeclare(app, package);
        _import(app, package);

        final findings = checkAdapterPackages(app);

        expect(findings, hasLength(1));
        expect(findings.single.title, contains(package));
        expect(findings.single.detail, contains('package:$package/'));
        expect(findings.single.fix, 'flutter pub add $package');
      });

      test('$package imported and declared is silent', () {
        final app = copySampleApp();
        _import(app, package);

        expect(checkAdapterPackages(app), isEmpty);
      });

      test('$package neither imported nor declared is silent', () {
        final app = copySampleApp();
        _undeclare(app, package);

        expect(checkAdapterPackages(app), isEmpty);
      });
    }

    test('an app with no lib directory reports nothing', () {
      final app = copySampleApp();
      Directory(app.libDir).deleteSync(recursive: true);

      expect(checkAdapterPackages(app), isEmpty);
    });
  });
}
