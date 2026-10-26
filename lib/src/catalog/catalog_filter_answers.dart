import 'package:flutter/foundation.dart';

import '../items/item_kind.dart';

/// Which of the two answers was given most recently.
///
/// The both-answered empty state offers to drop exactly one filter, and it
/// drops the one that narrowed last — the reader's most recent decision is the
/// one they are most likely to want back.
enum CatalogFilterNarrowing {
  /// Neither question is answered.
  none,

  /// The language answer was the most recent.
  language,

  /// The kind answer was the most recent.
  kind,
}

/// One source's two filter answers.
///
/// A value, not a store: it lives for one visit to one source, in the surface
/// that is showing it, and nothing about it is written to disk.
@immutable
class CatalogFilterAnswers {
  /// Holds one pair of answers.
  const CatalogFilterAnswers({
    this.languageCode,
    this.kind,
    this.lastNarrowed = CatalogFilterNarrowing.none,
  });

  /// The language the reader answered with, or null when the pill is
  /// unanswered.
  final String? languageCode;

  /// The kind the reader answered with, or null when the pill is unanswered.
  final ItemKind? kind;

  /// Which answer was given last.
  final CatalogFilterNarrowing lastNarrowed;

  /// Both pills unanswered — the state every source opens in on a cold launch.
  static const CatalogFilterAnswers unanswered = CatalogFilterAnswers();

  /// True when both questions carry an answer.
  bool get bothAnswered => languageCode != null && kind != null;

  /// This pair with the language answered, or dropped when [code] is null.
  CatalogFilterAnswers withLanguage(String? code) => CatalogFilterAnswers(
    languageCode: code,
    kind: kind,
    lastNarrowed: code == null
        ? _remaining(kind, null)
        : CatalogFilterNarrowing.language,
  );

  /// This pair with the kind answered, or dropped when [next] is null.
  CatalogFilterAnswers withKind(ItemKind? next) => CatalogFilterAnswers(
    languageCode: languageCode,
    kind: next,
    lastNarrowed: next == null
        ? _remaining(null, languageCode)
        : CatalogFilterNarrowing.kind,
  );

  /// This pair with the language answer dropped.
  CatalogFilterAnswers withoutLanguage() => withLanguage(null);

  /// This pair with the kind answer dropped.
  CatalogFilterAnswers withoutKind() => withKind(null);

  /// After a drop, the answer still standing is the one that narrowed last.
  static CatalogFilterNarrowing _remaining(ItemKind? kind, String? code) {
    if (code != null) return CatalogFilterNarrowing.language;
    if (kind != null) return CatalogFilterNarrowing.kind;
    return CatalogFilterNarrowing.none;
  }
}
