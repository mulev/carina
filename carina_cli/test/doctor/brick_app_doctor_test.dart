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

/// Renders the brick for [argv] and runs `carina generate` over the result,
/// which is the tree a developer has the moment `carina new` returns.
Future<TargetApp> _generatedApp(List<String> argv) async {
  final rendered = await renderBrick(argv);
  final app = TargetApp.at(rendered.path);
  await CarinaCommandRunner().run(['generate', '--root', app.root]);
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
