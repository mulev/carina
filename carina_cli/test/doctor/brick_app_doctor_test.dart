/// The doctor, run against what `carina new` actually writes.
///
/// Every other doctor suite runs against `test/fixtures/sample_app`, a
/// hand-maintained fablum miniature. Brick output was never checked, the two
/// trees drifted, and `carina doctor` spent that time reporting six errors on
/// every app the brick produced. This file is the comparison nothing was
/// making.
library;

import 'dart:io';

import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:carina_cli/src/doctor/declared_imports_checks.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/doctor/wiring_checks.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:test/test.dart';

import '../helpers/render_brick.dart';

/// Renders the brick for [argv] and runs `carina generate` over the result.
///
/// Brick plus `generate`, not the whole of `carina new`: that command also
/// runs `flutter create`, `pub get` and the formatter, none of which this
/// suite needs or can reach offline. The missing half is why `checkIdentity`
/// is not called below — there is no `android/` or `ios/` tree for it to read,
/// and adding it here would report platform directories the brick never
/// writes.
Future<TargetApp> _generatedApp(List<String> argv) async {
  final rendered = await renderBrick(argv);
  final app = TargetApp.at(rendered.path);
  final code = await CarinaCommandRunner().run([
    'generate',
    '--root',
    app.root,
  ]);
  expect(code, 0, reason: 'carina generate failed on the rendered brick');
  return app;
}

CarinaYaml _yamlOf(TargetApp app) => CarinaYaml.parse(
  File(app.carinaYaml).readAsStringSync(),
  path: app.carinaYaml,
);

void main() {
  group('the doctor on brick output', () {
    test('a default app has nothing for the doctor to report', () async {
      final app = await _generatedApp(['demo_app']);

      expect(checkWiring(_yamlOf(app), app), isEmpty);
      expect(checkDeclaredImports(app), isEmpty);
    });

    test(
      'an app with every facet on has nothing for the doctor to report',
      () async {
        final app = await _generatedApp(['demo_app', '--all']);

        expect(checkWiring(_yamlOf(app), app), isEmpty);
        expect(checkDeclaredImports(app), isEmpty);
      },
    );
  });
}
