import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import 'ios_strings.dart';
import 'locale_payload.dart';

/// Binds the `l10n ios-strings` flags to one strings-table update run.
class L10nIosStringsCommand extends Command<int> {
  /// Registers `--dry-run`.
  ///
  /// [readStdin] exists so a test can supply the payload the `-` source would
  /// otherwise read from the process's own stdin.
  L10nIosStringsCommand({this.readStdin = readAllStdin}) {
    argParser.addFlag(
      'dry-run',
      negatable: false,
      help: 'Report what would change and write nothing.',
    );
  }

  /// Supplies the payload when the source argument is `-`.
  final String Function() readStdin;

  @override
  String get name => 'ios-strings';

  @override
  String get description =>
      'Upsert translated strings into the per-locale '
      'ios/Runner/<locale>.lproj/Localizable.strings tables that back '
      'NSLocalizedString. English is the development region and resolves to '
      'the key itself, so a payload normally has no en block.';

  @override
  String get invocation =>
      'carina l10n ios-strings [--dry-run] <translations.json | ->';

  @override
  int run() {
    if (argResults!.rest.isEmpty) {
      print('usage: $invocation');
      return 2;
    }

    final app = TargetApp.at(globalResults!['root']! as String);
    if (!Directory(app.iosRunnerDir).existsSync()) {
      // Without this the run would create the whole tree somewhere a wrong
      // --root points at, report every locale as written, and exit 0 while
      // the real tables never moved.
      print('  ✗ no ios/Runner at ${app.iosRunnerDir}');
      return 2;
    }

    final Map<String, Map<String, String>> updates;
    try {
      updates = localeUpdates(payloadFrom(argResults!.rest.first, readStdin));
    } on FormatException catch (error) {
      print('  ✗ ${error.message}');
      return 2;
    }

    final dryRun = argResults!.flag('dry-run');
    var added = 0;
    var updated = 0;
    for (final outcome in upsertIosStrings(
      app.iosRunnerDir,
      updates,
      dryRun: dryRun,
    )) {
      added += outcome.added;
      updated += outcome.updated;
      print(
        '  ${dryRun ? 'DRY-RUN' : '      OK'}  '
        '${outcome.name}: +${outcome.added} added, ~${outcome.updated} updated',
      );
    }
    print('');
    print(
      '${dryRun ? '[dry run] ' : ''}Done — $added added, $updated updated.',
    );
    return 0;
  }
}
