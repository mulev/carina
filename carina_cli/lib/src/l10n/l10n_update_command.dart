import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'arb_layout.dart';
import 'arb_update.dart';

/// Reads all of stdin as UTF-8, which is what the `-` source means.
String readAllStdin() {
  final bytes = <int>[];
  for (
    var byte = stdin.readByteSync();
    byte >= 0;
    byte = stdin.readByteSync()
  ) {
    bytes.add(byte);
  }
  return utf8.decode(bytes);
}

/// Binds the `l10n update` flags to one ARB update run.
class L10nUpdateCommand extends Command<int> {
  /// Registers `--dry-run` and `--delete`.
  ///
  /// [readStdin] exists so a test can supply the payload the `-` source would
  /// otherwise read from the process's own stdin.
  L10nUpdateCommand({this.readStdin = readAllStdin}) {
    argParser
      ..addFlag(
        'dry-run',
        negatable: false,
        help:
            'Report what would change and write nothing. Exits 0 either way: '
            'this previews a payload you are about to apply, it is not a CI '
            'drift gate.',
      )
      ..addFlag(
        'delete',
        negatable: false,
        help:
            'Remove every key in {"keys": ["keyName"]} from every locale ARB, '
            'the template locale included.',
      );
  }

  /// Supplies the payload when the source argument is `-`.
  final String Function() readStdin;

  @override
  String get name => 'update';

  @override
  String get description =>
      'Upsert translated strings into the locale ARB files, or delete keys '
      'from all of them.';

  @override
  String get invocation =>
      'carina l10n update [--dry-run] [--delete] <translations.json | ->';

  @override
  int run() {
    if (argResults!.rest.isEmpty) {
      print('usage: $invocation');
      return 2;
    }

    final ArbLayout layout;
    try {
      layout = ArbLayout.of(TargetApp.at(globalResults!['root']! as String));
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    final source = argResults!.rest.first;
    final String raw;
    if (source == '-') {
      raw = readStdin();
    } else {
      final file = File(source);
      if (!file.existsSync()) {
        print('  ✗ no payload at $source');
        return 2;
      }
      raw = file.readAsStringSync();
    }

    final Object? payload;
    try {
      payload = jsonDecode(raw);
    } on FormatException catch (error) {
      print('  ✗ $source is not JSON: ${error.message}');
      return 2;
    }

    final dryRun = argResults!.flag('dry-run');
    final update = ArbUpdate(layout);
    return argResults!.flag('delete')
        ? _delete(update, payload, dryRun: dryRun)
        : _upsert(update, payload, dryRun: dryRun);
  }

  int _delete(ArbUpdate update, Object? payload, {required bool dryRun}) {
    final keys = payload is Map ? payload['keys'] : null;
    if (keys is! List || keys.any((key) => key is! String)) {
      print('  ✗ delete mode expects payload: {"keys": ["keyName"]}');
      return 2;
    }

    var total = 0;
    for (final outcome in update.delete(keys.cast<String>(), dryRun: dryRun)) {
      total += outcome.removed;
      print(
        '  ${dryRun ? 'DRY-RUN' : ' REMOVED'}  '
        '${outcome.name}: -${outcome.removed} removed',
      );
    }
    print('');
    print('${dryRun ? '[dry run] ' : ''}Done — $total removed.');
    return 0;
  }

  int _upsert(ArbUpdate update, Object? payload, {required bool dryRun}) {
    final Map<String, Map<String, String>> updates;
    try {
      updates = _asUpdates(payload);
    } on FormatException catch (error) {
      print('  ✗ ${error.message}');
      return 2;
    }

    var added = 0;
    var updated = 0;
    var unchanged = 0;
    for (final outcome in update.upsert(updates, dryRun: dryRun)) {
      if (outcome.missing) {
        print('  MISSING  ${outcome.name}');
        continue;
      }
      added += outcome.counts.added;
      updated += outcome.counts.updated;
      unchanged += outcome.counts.unchanged;
      final parts = [
        if (outcome.counts.added > 0) '+${outcome.counts.added} added',
        if (outcome.counts.updated > 0) '~${outcome.counts.updated} updated',
        if (outcome.counts.unchanged > 0)
          '=${outcome.counts.unchanged} unchanged',
      ];
      print(
        '  ${dryRun ? 'DRY-RUN' : '      OK'}  '
        '${outcome.name}: ${parts.isEmpty ? 'no change' : parts.join(', ')}',
      );
    }
    print('');
    print(
      '${dryRun ? '[dry run] ' : ''}'
      'Done — $added added, $updated updated, $unchanged unchanged.',
    );
    return 0;
  }
}

Map<String, Map<String, String>> _asUpdates(Object? payload) {
  if (payload is! Map) {
    throw const FormatException('payload must be {"locale": {"key": "value"}}');
  }
  final updates = <String, Map<String, String>>{};
  for (final locale in payload.entries) {
    final keys = locale.value;
    if (keys is! Map) {
      throw FormatException('${locale.key} must map keys to strings');
    }
    final values = <String, String>{};
    for (final pair in keys.entries) {
      final value = pair.value;
      if (value is! String) {
        throw FormatException('${locale.key}.${pair.key} must be a string');
      }
      values['${pair.key}'] = value;
    }
    updates['${locale.key}'] = values;
  }
  return updates;
}
