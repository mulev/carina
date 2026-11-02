import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'arb_layout.dart';
import 'l10n_config.dart';
import 'l10n_error.dart';
import 'review_prompt.dart';
import 'review_status.dart';

/// Binds the `l10n review` subcommand's flags to one read-only run.
///
/// Both modes write their report to stdout, because a caller pipes `--list`
/// into `jq` and `--prompt` into an agent. Diagnostics go to stderr so neither
/// pipe has to filter them out.
class L10nReviewCommand extends Command<int> {
  /// Registers the two mode flags and the two filters.
  L10nReviewCommand() {
    argParser
      ..addFlag(
        'list',
        negatable: false,
        help: 'Print pending and done locales as JSON.',
      )
      ..addOption(
        'prompt',
        valueHelp: 'locale',
        help: 'Print the review brief for one locale.',
      )
      ..addOption(
        'only',
        valueHelp: 'a,b',
        help: 'Comma-separated locale filter. Ignored by --prompt.',
      )
      ..addFlag(
        'force',
        negatable: false,
        help: 'Treat reviewed locales as pending. Ignored by --prompt.',
      );
  }

  @override
  String get name => 'review';

  @override
  String get description =>
      'Report which locales need a translation review, and brief one.';

  @override
  int run() {
    final app = TargetApp.at(globalResults!['root']! as String);
    final listMode = argResults!.flag('list');
    final promptLocale = argResults!.option('prompt');
    if (listMode == (promptLocale != null)) {
      usageException('pass exactly one of --list or --prompt <locale>.');
    }

    final ArbLayout layout;
    try {
      layout = ArbLayout.of(app);
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    if (listMode) {
      final status = ReviewStatus.scan(
        app,
        layout,
        only: argResults!
            .option('only')
            ?.split(',')
            .map((part) => part.trim())
            .toList(),
        force: argResults!.flag('force'),
      );
      for (final locale in status.missingArb) {
        stderr.writeln('MISSING-ARB  $locale');
      }
      print(status.render());
      return 0;
    }

    final L10nConfig config;
    try {
      config = L10nConfig.load(app);
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    final String prompt;
    try {
      prompt = buildReviewPrompt(
        layout: layout,
        config: config,
        locale: promptLocale!,
        outputPath: p.normalize(p.absolute(app.l10nReviewFor(promptLocale))),
      );
    } on L10nError catch (error) {
      stderr.writeln(error.message);
      return 1;
    }

    Directory(app.l10nReviewsDir).createSync(recursive: true);
    print(prompt);
    return 0;
  }
}
