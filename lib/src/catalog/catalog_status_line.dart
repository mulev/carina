import 'package:flutter/material.dart';

import '../../l10n/carina_localizations.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';

/// What the list under the trail is.
///
/// Every list screen in the catalog is one of these four: the source's front
/// page, one of its ways in, a crumb one level deeper, or a search.
enum CatalogListKind {
  /// The source's own front page.
  frontPage,

  /// One of the front page's ways in.
  wayIn,

  /// A level deeper than a way in.
  crumb,

  /// The answer to a query.
  search,
}

/// Who narrowed this list and in whose words, as one value.
///
/// A plain value and nothing else, so the whole grammar can be settled without
/// mounting anything; the surface that renders it supplies the wording.
@immutable
class CatalogStatusLineSpec {
  /// Describes one list the source's own shape produced.
  const CatalogStatusLineSpec({
    required this.kind,
    required this.subject,
    this.sourceName,
    this.sourceCount,
    this.sourceLanguage,
    this.sourceKind,
    this.shownCount,
    this.totalCount,
    this.nothingToNarrow = false,
  }) : groupedCount = null,
       groupedAxis = null;

  /// Describes a list the app grouped itself: how many rows are on screen and
  /// what they were grouped by. Neither half is the source's word, so this
  /// spec reads no [CatalogListKind] branch.
  const CatalogStatusLineSpec.grouped({
    required int count,
    required String axis,
  }) : groupedCount = count,
       groupedAxis = axis,
       kind = CatalogListKind.wayIn,
       subject = '',
       sourceName = null,
       sourceCount = null,
       sourceLanguage = null,
       sourceKind = null,
       shownCount = null,
       totalCount = null,
       nothingToNarrow = false;

  /// How many rows the app grouped, and the already-translated name of the
  /// axis it grouped them by. Null on every line the source's own shape wrote.
  final int? groupedCount;

  /// The axis name, already translated. Null unless [groupedCount] is set.
  final String? groupedAxis;

  /// What kind of list this is.
  final CatalogListKind kind;

  /// The source's own words for this list: a way-in title, a crumb, or the
  /// query a reader typed.
  final String subject;

  /// The source's name, as it was saved.
  final String? sourceName;

  /// The count the source wrote, verbatim — "18 items". A String and not an
  /// int: carina never re-pluralises a source's own phrase.
  final String? sourceCount;

  /// Set when the source itself answered the language question, with the
  /// language already named in the reader's words.
  final String? sourceLanguage;

  /// Set when the source itself answered the kind question.
  final String? sourceKind;

  /// How many rows are on screen once the app narrowed them, or null when the
  /// app narrowed nothing.
  final int? shownCount;

  /// How many rows the source answered with, or null when the app narrowed
  /// nothing.
  final int? totalCount;

  /// True for the one line that says a source answers neither question.
  final bool nothingToNarrow;

  static const String _separator = ' · ';

  bool get _sourceNarrowed => sourceLanguage != null || sourceKind != null;

  bool get _appNarrowed => shownCount != null && totalCount != null;

  /// This line, in the reader's own language.
  ///
  /// The whole grammar is here rather than in the widget, so every sentence
  /// the catalog can produce is asserted without mounting anything.
  String text(CarinaLocalizations l10n) {
    if (groupedCount != null) {
      return l10n.catalogGroupedBy(groupedCount!, groupedAxis!);
    }
    if (nothingToNarrow) {
      return l10n.catalogStatusSourceNarrowed('none', '', '', '', '', '', '');
    }
    final base = _sourceNarrowed ? _sourceHalf(l10n) : _plainBase(l10n);
    if (!_appNarrowed) return base;
    return '$base$_separator'
        '${l10n.catalogStatusAppNarrowed(shownCount!, totalCount!)}';
  }

  /// The half nobody but the source wrote.
  ///
  /// An app-narrowed way in drops "the source's own order": the source no
  /// longer owns the order of what is left on screen.
  String _plainBase(CarinaLocalizations l10n) => switch (kind) {
    CatalogListKind.frontPage || CatalogListKind.wayIn =>
      _appNarrowed ? subject : l10n.catalogStatusWayIn(subject),
    CatalogListKind.crumb =>
      sourceCount == null
          ? subject
          : l10n.catalogStatusCrumb(subject, sourceCount!),
    // Nobody but the reader narrowed it, and the source published no count of
    // its own, so the countless sentence is the only one this line produces.
    CatalogListKind.search => l10n.catalogResultsFor(subject),
  };

  String _sourceHalf(CarinaLocalizations l10n) => switch (kind) {
    CatalogListKind.frontPage ||
    CatalogListKind.wayIn => l10n.catalogStatusSourceNarrowed(
      'wayIn',
      sourceName ?? '',
      sourceLanguage ?? '',
      subject,
      '',
      '',
      '',
    ),
    CatalogListKind.crumb => l10n.catalogStatusSourceNarrowed(
      'crumb',
      '',
      sourceLanguage ?? '',
      '',
      subject,
      '',
      '',
    ),
    CatalogListKind.search => l10n.catalogStatusSourceNarrowed(
      'search',
      sourceName ?? '',
      '',
      '',
      '',
      sourceKind ?? '',
      subject,
    ),
  };
}

/// The one line under the trail, on every list screen.
///
/// A null [spec] draws the line's own height with no words in it, so the
/// layout does not jump while a screen is still deciding what it is looking
/// at, and the announcement fires once when the words arrive.
class CatalogStatusLine extends StatelessWidget {
  /// Draws [spec].
  const CatalogStatusLine({required this.spec, super.key});

  /// What this line says, or null while the screen is still deciding.
  final CatalogStatusLineSpec? spec;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      spec?.text(context.carinaL10n) ?? '',
      style: CarinaTypography.footnote.copyWith(
        color: context.carinaColors.secondaryLabel,
      ),
    ),
  );
}
