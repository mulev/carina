// Fails when an ARB key still holds the English string in every one of the 50
// non-English locales. That means nobody translated it: a real translation
// matches English in a handful of languages at most, never in all of them.
// Keys that are the same word everywhere on purpose are named below.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The keys allowed to stay English in every locale, with the reason for each.
/// Adding a key here is a product decision, not a way to silence a red run.
const Map<String, String> _sameInEveryLanguage = {};

void main() {
  test('no key keeps its English value in every locale', () {
    final arbs = Directory('lib/l10n')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.arb'))
        .toList();
    final english = _strings(
      arbs.firstWhere((f) => f.path.endsWith('carina_en.arb')),
    );
    final translations = arbs
        .where((f) => !f.path.endsWith('carina_en.arb'))
        .map(_strings)
        .toList();

    // Without this, a guard that listed no file would pass every key silently.
    expect(translations, hasLength(50), reason: 'Carina ships 51 locales');

    final untranslated = <String>[];
    english.forEach((key, value) {
      if (_sameInEveryLanguage.containsKey(key)) {
        return;
      }
      if (translations.every((t) => t[key] == value)) {
        untranslated.add(key);
      }
    });
    untranslated.sort();

    expect(
      untranslated,
      isEmpty,
      reason:
          'These keys hold the English string in all 50 other locales, so no '
          'one translated them:\n${untranslated.join('\n')}\n'
          'Translate each one, or add it to _sameInEveryLanguage with the '
          'reason it is the same word in every language.',
    );
  });
}

Map<String, String> _strings(File file) {
  final arb = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final entry in arb.entries)
      if (!entry.key.startsWith('@') && entry.value is String)
        entry.key: entry.value as String,
  };
}
