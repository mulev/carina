import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'arb_layout.dart';
import 'l10n_config.dart';
import 'l10n_error.dart';
import 'review_apply.dart';
import 'review_prompt.dart';
import 'review_status.dart';
import 'review_summary.dart';

/// Python's `json.dumps(..., ensure_ascii=False, indent=2)`: two-space
/// indent, non-ASCII emitted raw.
const _json = JsonEncoder.withIndent('  ');

/// Binds the `l10n review` subcommand's modes to one engine call each.
///
/// Every mode writes its report to stdout, because a caller pipes `--list`
/// and `--summary` into `jq` and `--prompt` into an agent. Diagnostics go to
/// stderr so neither pipe has to filter them out.
class L10nReviewCommand extends Command<int> {
  /// Registers the four mode flags and the two filters.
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
        'summary',
        negatable: false,
        help: 'Roll up the reviews written so far (JSON).',
      )
      ..addFlag(
        'apply',
        negatable: false,
        help: 'Merge accepted rewrites into each locale ARB.',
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
    final promptLocale = argResults!.option('prompt');
    final modes = [
      argResults!.flag('list'),
      promptLocale != null,
      argResults!.flag('summary'),
      argResults!.flag('apply'),
    ].where((mode) => mode).length;
    if (modes != 1) {
      usageException(
        'pass exactly one of --list, --prompt <locale>, --summary or --apply.',
      );
    }

    final ArbLayout layout;
    try {
      layout = ArbLayout.of(app);
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }
    final only = argResults!
        .option('only')
        ?.split(',')
        .map((part) => part.trim())
        .toList();

    if (argResults!.flag('list')) {
      final status = ReviewStatus.scan(
        app,
        layout,
        only: only,
        force: argResults!.flag('force'),
      );
      for (final locale in status.missingArb) {
        stderr.writeln('MISSING-ARB  $locale');
      }
      print(status.render());
      return 0;
    }

    if (argResults!.flag('summary')) {
      print(_json.convert(summarizeReviews(app, layout, only)));
      return 0;
    }

    final L10nConfig config;
    try {
      config = L10nConfig.load(app);
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    try {
      if (promptLocale != null) {
        final prompt = buildReviewPrompt(
          layout: layout,
          config: config,
          locale: promptLocale,
          outputPath: p.normalize(p.absolute(app.l10nReviewFor(promptLocale))),
        );
        Directory(app.l10nReviewsDir).createSync(recursive: true);
        print(prompt);
        return 0;
      }
      final plan = planReviewApply(app: app, layout: layout, only: only);
      for (final write in plan.writes.entries) {
        File(write.key).writeAsStringSync(write.value);
      }
      print(_json.convert(plan.toJson(config.nextStep)));
      return 0;
    } on L10nError catch (error) {
      stderr.writeln(error.message);
      return 1;
    }
  }
}
