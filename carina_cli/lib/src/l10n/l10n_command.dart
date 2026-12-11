import 'package:args/command_runner.dart';

import 'ios_command.dart';
import 'ios_strings_command.dart';
import 'l10n_update_command.dart';
import 'review_command.dart';

/// Groups the locale subcommands under one `l10n` verb.
class L10nCommand extends Command<int> {
  /// Registers every `l10n` subcommand.
  L10nCommand() {
    addSubcommand(L10nUpdateCommand());
    addSubcommand(L10nReviewCommand());
    addSubcommand(L10nIosCommand());
    addSubcommand(L10nIosStringsCommand());
  }

  @override
  String get name => 'l10n';

  @override
  String get description =>
      'The localization pipeline: ARB updates, translation review, iOS '
      'locale wiring.';
}
