import 'package:flutter/foundation.dart';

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
}
