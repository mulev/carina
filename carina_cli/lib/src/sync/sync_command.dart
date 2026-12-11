import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'identity_sync.dart';
import 'sync_report.dart';
import 'test_rig_target.dart';

/// Binds the `sync` subcommand's flags to one sync run.
///
/// The project root comes from the runner's global `--root`, so this command
/// adds exactly two flags and no third.
class SyncCommand extends Command<int> {
  /// Registers `--dry-run` and `--no-stale-check`.
  SyncCommand() {
    argParser
      ..addFlag(
        'dry-run',
        negatable: false,
        help:
            'Report what would change and write nothing. Exits 1 when '
            'anything would, so CI can gate on drift.',
      )
      ..addFlag(
        'stale-check',
        defaultsTo: true,
        help: 'Report artifacts that still carry a previous identity.',
      );
  }

  @override
  String get name => 'sync';

  @override
  String get description =>
      "Write carina.yaml's identity into every native project.";

  @override
  Future<int> run() async {
    final app = TargetApp.at(globalResults!['root']! as String);
    final source = File(app.carinaYaml);
    if (!source.existsSync()) {
      print(
        'no carina.yaml at ${app.carinaYaml}; sync writes what that file '
        'declares, so there is nothing to write',
      );
      return 2;
    }

    final CarinaYaml config;
    try {
      config = CarinaYaml.parse(
        source.readAsStringSync(),
        path: app.carinaYaml,
      );
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    final dryRun = argResults!.flag('dry-run');
    final SyncReport report;
    try {
      report = IdentitySync(
        app,
        config,
        testRigTarget: await TestRigTarget.render(config),
      ).run(dryRun: dryRun, staleCheck: argResults!.flag('stale-check'));
    } on MissingPlatformException catch (error) {
      print('  ✗ $error');
      return 1;
    }

    print('Carina sync — ${app.root}${dryRun ? ' (dry run)' : ''}');
    print('');
    print(report.render());
    return report.exitCode;
  }
}
