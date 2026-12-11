import 'dart:convert';
import 'dart:io';

import 'arb_layout.dart';
import 'l10n_config.dart';
import 'l10n_error.dart';
import 'language_names.dart';

/// The review brief, with one hole per thing that differs between two runs:
/// the language, the locale, the three ARB payloads, the path to write to, and
/// the five lines `carina_l10n.yaml` supplies. Ported from
/// `scripts/validate_l10n.py:97-182`; the only edits are those holes and the
/// un-doubling of the braces Python needed for `str.format`.
const _promptTemplate = r'''<role>
You are a senior bilingual mobile-app localization editor. Native fluency in {language} and English. You have shipped UI copy for consumer apps and know what reads as native vs translated. You also know Flutter ARB / ICU placeholder syntax cold.
</role>

<task>
Audit the {language} translation of {product} ({locale}) against the English source. Flag every key with a real problem. For passing keys, say nothing. Score the locale overall on three dimensions and write the result to {output_path}.
</task>

<inputs>
<english_source>
{english_json}
</english_source>

<key_descriptions>
{descriptions_json}
</key_descriptions>

<translation locale="{locale}">
{translation_json}
</translation>
</inputs>

<dimensions>
1. accuracy — same meaning and scope as EN. Flag omissions, additions, drift, softened/strengthened claims, wrong UI action verbs.
2. nativeness — reads as if a native UI writer wrote it. Flag calques, EN word order, unnatural punctuation/casing, register mismatch (too formal/informal for a {register}), awkward collocations.
3. ui_fit — fits a mobile UI: ICU placeholders preserved exactly, plural forms correct for the target language, length reasonable for a button/label/toast, punctuation/casing matches platform UI norms.
</dimensions>

<rules>
{genericity_rule}
{untranslated_rule}
- ICU placeholders like {count}, {title}, {count, plural, =1{...} other{...}} MUST be preserved verbatim in structure. Plural categories must match the target language's CLDR rules (e.g., Russian needs =1/few/many/other; Chinese needs only "other").
- Score the locale overall on each dimension 1–5. 5 = ship as-is. 4 = minor nits only. 3 = passable but weak. 2 = several noticeable issues. 1 = needs broad rewrite. Be strict on nativeness — pervasive calques get ≤3.
- Every English key is guaranteed to exist in the translation (key sets are identical). Do not flag "missing key".
- Provide "suggested" full replacement string ONLY when the existing translation is wrong or weak. Suggested must preserve placeholders verbatim and respect the untranslated-token rule. If a key is fine, do NOT include it in "issues".
- If a translation is left identical to EN when it should be localized, flag it with "suggested" set to a proper translation.
- Do not flag idiomatic divergence from EN if the UI intent lands equally or better.
- Do not invent issues to fill the report. Empty issues map is a valid output.
</rules>

<output_format>
Return ONE JSON object. No prose before or after. Schema:

{
  "locale": "{locale}",
  "issues": {
    "<keyName>": {
      "issues": [string],
      "suggested": string|null
    }
  },
  "overall": {
    "accuracy": int,
    "nativeness": int,
    "ui_fit": int,
    "ship_ready": bool,
    "weakest_dimension": "accuracy" | "nativeness" | "ui_fit",
    "summary": string
  }
}

Write this JSON to {output_path} using the Write tool. ship_ready = true only when every overall dimension is ≥4 AND no listed key issue is severe (broken placeholder, wrong meaning, untranslated EN where it should be local).
</output_format>

{example_block}Begin.''';

/// Renders the review brief for [locale] against [layout]'s ARB pair.
///
/// Throws [L10nError] when the locale has no ARB, or when it has one but no
/// entry in [languageNames] — in that order, because a filename typo is the
/// likelier mistake and its message names the path that is missing.
String buildReviewPrompt({
  required ArbLayout layout,
  required L10nConfig config,
  required String locale,
  required String outputPath,
}) {
  final arbPath = layout.arbFor(locale);
  if (!File(arbPath).existsSync()) {
    throw L10nError('ERROR: $arbPath not found');
  }
  final language = languageNames[locale];
  if (language == null) {
    throw L10nError("ERROR: no language name for '$locale' in LANGUAGE_NAMES");
  }

  final (english, descriptions) = _splitArb(
    ArbDocument.read(layout.templatePath).entries,
  );
  final (translation, _) = _splitArb(ArbDocument.read(arbPath).entries);

  const encoder = JsonEncoder.withIndent('  ');
  var out = _promptTemplate
      .replaceAll('{product}', config.product)
      .replaceAll('{register}', config.register)
      .replaceAll('{language}', language)
      .replaceAll('{locale}', locale)
      .replaceAll('{output_path}', outputPath);

  out = config.genericityRule == null
      ? out.replaceFirst('{genericity_rule}\n', '')
      : out.replaceFirst('{genericity_rule}', '- ${config.genericityRule}');

  out = config.keepUntranslated.isEmpty
      ? out.replaceFirst('{untranslated_rule}\n', '')
      : out.replaceFirst(
          '{untranslated_rule}',
          '- Keep these tokens untranslated everywhere they appear: '
              '${config.keepUntranslated.join(', ')}.',
        );

  out = out.replaceFirst(
    '{example_block}',
    config.example == null
        ? ''
        : '<example>\n${config.example!.trimRight()}\n</example>\n\n',
  );

  // The three payloads go in last: an ARB value that happens to spell one of
  // the holes above must not be substituted a second time.
  return out
      .replaceAll('{english_json}', encoder.convert(english))
      .replaceAll('{descriptions_json}', encoder.convert(descriptions))
      .replaceAll('{translation_json}', encoder.convert(translation));
}

/// Splits an ARB into its strings and its per-key descriptions, in file order.
///
/// `@@`-keys reach neither map, and an `@`-key contributes a description and
/// nothing else — its placeholder metadata is not something the brief can use.
(Map<String, Object?>, Map<String, String>) _splitArb(
  Map<String, dynamic> arb,
) {
  final strings = <String, Object?>{};
  final descriptions = <String, String>{};
  for (final entry in arb.entries) {
    if (entry.key.startsWith('@@')) continue;
    if (entry.key.startsWith('@')) {
      final value = entry.value;
      if (value is Map && value['description'] is String) {
        descriptions[entry.key.substring(1)] = value['description'] as String;
      }
      continue;
    }
    strings[entry.key] = entry.value;
  }
  return (strings, descriptions);
}
