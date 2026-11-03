import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// One `.strings` table's share of an update run.
typedef StringsOutcome = ({String name, int added, int updated});

final _pair = RegExp(
  r'^\s*"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;\s*$',
);

String _unescape(String value) =>
    value.replaceAll(r'\"', '"').replaceAll(r'\\', r'\');

String _escape(String value) =>
    value.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

/// Reads a `"key" = "value";` table into a map.
///
/// Every other line — comments, blank lines, `/* MARK */` banners — is
/// dropped, which is what the Python this replaces did and the reason a table
/// is only ever rewritten when a key actually moved.
Map<String, String> parseStringsTable(String text) {
  final result = <String, String>{};
  for (final line in const LineSplitter().convert(text)) {
    final match = _pair.firstMatch(line);
    if (match != null) {
      result[_unescape(match.group(1)!)] = _unescape(match.group(2)!);
    }
  }
  return result;
}

/// Renders [data] as a key-sorted `"key" = "value";` table.
String renderStringsTable(Map<String, String> data) {
  final keys = data.keys.toList()..sort();
  return keys
      .map((key) => '"${_escape(key)}" = "${_escape(data[key]!)}";\n')
      .join();
}

/// Applies [updates] to the `Localizable.strings` tables under [runnerDir].
///
/// Locales are visited in sorted order. A table whose content did not move is
/// left on disk byte for byte, so the comments and ordering the parser
/// discards survive every run that changes nothing.
List<StringsOutcome> upsertIosStrings(
  String runnerDir,
  Map<String, Map<String, String>> updates, {
  required bool dryRun,
}) {
  final outcomes = <StringsOutcome>[];
  for (final locale in updates.keys.toList()..sort()) {
    final file = File(
      p.join(runnerDir, '$locale.lproj', 'Localizable.strings'),
    );
    final data = file.existsSync()
        ? parseStringsTable(file.readAsStringSync())
        : <String, String>{};

    var added = 0;
    var updated = 0;
    for (final entry in updates[locale]!.entries) {
      final current = data[entry.key];
      if (current == entry.value) continue;
      current == null ? added++ : updated++;
      data[entry.key] = entry.value;
    }

    if (!dryRun && (added > 0 || updated > 0)) {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(renderStringsTable(data));
    }
    outcomes.add((
      name: '$locale.lproj/Localizable.strings',
      added: added,
      updated: updated,
    ));
  }
  return outcomes;
}
