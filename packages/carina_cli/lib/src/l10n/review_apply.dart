import 'dart:convert';
import 'dart:io';

import '../doctor/target_app.dart';
import 'arb_layout.dart';
import 'l10n_error.dart';

final _placeholder = RegExp(r'\{([a-zA-Z_][a-zA-Z0-9_]*)');

/// The ICU placeholder names [value] opens.
///
/// Ported from `_PH_RE` in `validate_l10n.py:294`: an opening brace followed
/// by an identifier, with **no closing brace required**. A plural branch body
/// therefore reads as a placeholder, which is why a rewritten plural string is
/// usually refused. A non-string value yields the empty set and never throws.
Set<String> placeholderNames(Object? value) => value is String
    ? _placeholder.allMatches(value).map((match) => match[1]!).toSet()
    : <String>{};

/// What `--apply` would do, computed without writing anything.
class ApplyPlan {
  /// Creates a plan from the rows and writes a run produced.
  ApplyPlan(this.applied, this.skipped, this.writes);

  /// One `{locale, key}` row per value that changes.
  final List<Map<String, Object?>> applied;

  /// One refusal row per suggestion that will not be merged.
  final List<Map<String, Object?>> skipped;

  /// ARB file path to the text that should replace it; empty when nothing
  /// moved.
  final Map<String, String> writes;

  /// The `--apply` payload. [nextStep] comes from `carina_l10n.yaml`.
  Map<String, Object?> toJson(String nextStep) => {
    'appliedCount': applied.length,
    'applied': applied,
    'skippedCount': skipped.length,
    'skipped': skipped,
    'nextStep': nextStep,
  };
}

/// Plans the merge of every accepted rewrite into its locale ARB.
///
/// Throws [L10nError] when the template ARB is missing: every suggestion is
/// compared against it, so there is nothing to compare without it.
ApplyPlan planReviewApply({
  required TargetApp app,
  required ArbLayout layout,
  List<String>? only,
}) {
  if (!File(layout.templatePath).existsSync()) {
    throw L10nError('no template ARB at ${layout.templatePath}');
  }
  final template = ArbDocument.read(layout.templatePath).entries;
  final english = {
    for (final entry in template.entries)
      if (!entry.key.startsWith('@')) entry.key: entry.value,
  };

  final applied = <Map<String, Object?>>[];
  final skipped = <Map<String, Object?>>[];
  final writes = <String, String>{};

  for (final locale in only ?? layout.locales()) {
    final arbPath = layout.arbFor(locale);
    final reviewPath = app.l10nReviewFor(locale);
    // 1. Either file missing: silent, no row.
    if (!File(arbPath).existsSync() || !File(reviewPath).existsSync()) continue;

    final Object? review;
    try {
      review = jsonDecode(File(reviewPath).readAsStringSync());
    } on FormatException {
      continue; // 2. Unparseable review: silent, no row.
    } on FileSystemException {
      continue;
    }
    if (review is! Map) continue;
    final issues = review['issues'];
    if (issues is! Map) continue; // Null or absent issues: nothing to do.

    final arb = ArbDocument.read(arbPath).entries;
    var changed = false;
    for (final entry in issues.entries) {
      final key = '${entry.key}';
      final info = entry.value;
      final suggested = info is Map ? info['suggested'] : null;
      // 3. Non-string or blank suggestion: silent, no row.
      if (suggested is! String || suggested.trim().isEmpty) continue;
      // 4. A key the locale ARB does not have.
      if (!arb.containsKey(key)) {
        skipped.add({'locale': locale, 'key': key, 'reason': 'key_not_in_arb'});
        continue;
      }
      // 5. Placeholder sets must match, English source against suggestion.
      final source = english[key];
      if (source is String) {
        final expected = placeholderNames(source);
        final got = placeholderNames(suggested);
        if (expected.length != got.length || !expected.containsAll(got)) {
          skipped.add({
            'locale': locale,
            'key': key,
            'reason': 'placeholder_mismatch',
            'expected': expected.toList()..sort(),
            'got': got.toList()..sort(),
          });
          continue;
        }
      }
      // 6 and 7. An equal value is a no-op and is not reported.
      if (arb[key] != suggested) {
        arb[key] = suggested;
        changed = true;
        applied.add({'locale': locale, 'key': key});
      }
    }
    // The rendered text always asks for a trailing newline, whatever the file
    // on disk had. That is `cmd_apply`'s behaviour, deliberately kept.
    if (changed) {
      writes[arbPath] = ArbDocument(arb, trailingNewline: true).render();
    }
  }
  return ApplyPlan(applied, skipped, writes);
}
