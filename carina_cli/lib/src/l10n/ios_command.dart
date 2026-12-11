import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'l10n_config.dart';
import 'lproj_wiring.dart';
import 'pbxproj_insert.dart';
import 'variant_group_sync.dart';

/// Binds the `l10n ios` subcommand's flags to one provisioning run.
class L10nIosCommand extends Command<int> {
  /// Registers `--seed` and `--dry-run`.
  L10nIosCommand() {
    argParser
      ..addOption(
        'seed',
        help:
            'The UUID seed this app provisioned under. Defaults to '
            'ios.lproj_seed in carina_l10n.yaml. A different seed rewrites '
            'ids the project already carries.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Report whether project.pbxproj would change and write nothing.',
      );
  }

  @override
  String get name => 'ios';

  @override
  String get description =>
      "Provision per-locale .lproj string resources in the app's iOS Runner.";

  @override
  int run() {
    final app = TargetApp.at(globalResults!['root']! as String);
    final infoPlist = File(app.iosInfoPlist);
    final pbxproj = File(app.iosPbxproj);
    if (!infoPlist.existsSync()) {
      print(
        'no Info.plist at ${app.iosInfoPlist}; nothing to read locales from',
      );
      return 2;
    }
    if (!pbxproj.existsSync()) {
      print('no project.pbxproj at ${app.iosPbxproj}; nothing to provision');
      return 2;
    }

    final String? seed;
    try {
      seed = argResults!.option('seed') ?? L10nConfig.load(app).lprojSeed;
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }
    if (seed == null) {
      print(
        'no UUID seed: pass --seed, or set ios.lproj_seed in '
        '${app.carinaL10nYaml}. A wrong seed writes references nothing owns.',
      );
      return 2;
    }

    final dryRun = argResults!.flag('dry-run');
    final original = pbxproj.readAsStringSync();
    final String updated;
    try {
      final locales = parseLocales(infoPlist.readAsStringSync());
      // Mutating first is what makes a refusal leave nothing behind: the
      // mutation reads nothing the provisioning writes.
      updated = mutatePbxproj(original, locales, seed);
      if (!dryRun) provisionLprojFiles(app.iosRunnerDir, locales);
    } on SeedMismatchException catch (error) {
      print('  ✗ $error');
      return 2;
    } on PbxprojFailure catch (error) {
      print('  ✗ $error');
      return 1;
    }

    if (dryRun) {
      print(
        updated != original
            ? 'project.pbxproj would change'
            : 'project.pbxproj unchanged',
      );
    } else if (updated != original) {
      pbxproj.writeAsStringSync(updated);
    }
    return 0;
  }
}
