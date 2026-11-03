import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// One `.strings` table's share of an update run.
typedef StringsOutcome = ({String name, int added, int updated});

final _pair = RegExp(
  r'^\s*"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;\s*$',
);

/// What a literal character becomes inside a quoted value. Applied per
/// character, so `\` carries no ordering hazard.
const _escapes = {
  '\\': r'\\',
  '"': r'\"',
  '\n': r'\n',
  '\r': r'\r',
  '\t': r'\t',
};

String _unescape(String value) {
  final buffer = StringBuffer();
  for (var i = 0; i < value.length; i++) {
    if (value[i] != r'\' || i + 1 == value.length) {
      buffer.write(value[i]);
      continue;
    }
    final escaped = value[++i];
    buffer.write(switch (escaped) {
      'n' => '\n',
      'r' => '\r',
      't' => '\t',
      _ => escaped,
    });
  }
  return buffer.toString();
}

/// Escapes [value] so the whole pair stays on one line.
///
/// A raw newline would end the line mid-value: the pair stops matching
/// [_pair], so the key vanishes on the next rewrite, and Apple's parser
/// rejects the malformed table wholesale, which costs the locale every key it
/// holds. The Python this replaces escaped only `\` and `"` and had that
/// defect; the four CarPlay values it ever wrote are single-line, so nothing
/// on disk depends on the old behaviour.
String _escape(String value) {
  final buffer = StringBuffer();
  for (final rune in value.split('')) {
    buffer.write(_escapes[rune] ?? rune);
  }
  return buffer.toString();
}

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
