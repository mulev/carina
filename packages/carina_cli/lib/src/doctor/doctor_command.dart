import 'dart:io';

import 'package:args/command_runner.dart';

import '../schema/carina_yaml.dart';
import '../sync/test_rig_target.dart';
import 'declared_imports_checks.dart';
import 'doctor_finding.dart';
import 'identity_checks.dart';
import 'stale_identity_checks.dart';
import 'target_app.dart';
import 'test_rig_checks.dart';
import 'toolchain_checks.dart';
import 'wiring_checks.dart';

/// Prints the collected findings and returns the process exit code.
class DoctorCommand extends Command<int> {
  @override
  String get name => 'doctor';

  @override
  String get description =>
      'Report where the app disagrees with its carina.yaml.';

  @override
  Future<int> run() async {
    final app = TargetApp.at(globalResults!['root']! as String);
    print('Carina doctor — ${app.root}');

    final source = File(app.carinaYaml);
    if (!source.existsSync()) {
      print(
        "no carina.yaml at ${app.root}; run 'carina new' to scaffold an app, "
        'or copy the template from carina/docs/04-development/cli.md',
      );
      return 1;
    }

    final CarinaYaml yaml;
    try {
      yaml = CarinaYaml.parse(source.readAsStringSync(), path: app.carinaYaml);
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 1;
    }

    final findings = [
      ...checkIdentity(yaml, app),
      ...checkWiring(yaml, app),
      ...checkDeclaredImports(app),
      ...checkTestRig(await TestRigTarget.render(yaml), yaml, app),
      ...checkStaleIdentity(yaml, app),
      ...checkToolchain(app),
    ]..sort((a, b) => a.severity.index.compareTo(b.severity.index));
    for (final finding in findings) {
      print('');
      print(finding.render());
    }

    final errors = findings
        .where((f) => f.severity == DoctorSeverity.error)
        .length;
    print('');
    print(
      findings.isEmpty
          ? 'no problems found'
          : '${_count(errors, 'error')}, '
                '${_count(findings.length - errors, 'warning')}',
    );
    return errors > 0 ? 1 : 0;
  }
}

String _count(int amount, String noun) =>
    '$amount $noun${amount == 1 ? '' : 's'}';
