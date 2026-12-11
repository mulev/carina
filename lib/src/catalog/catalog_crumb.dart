import 'package:flutter/foundation.dart';

/// One level of a trail: its address, the source's title for it, and the
/// source's note on it.
///
/// Crumb titles after the first are the source's own words — never translated,
/// reworded or title-cased. The first crumb is the source itself and carries
/// the saved record's own title until the root response says what the source
/// is called.
///
/// [summary] is the note the source wrote on the row that was tapped — "18
/// items", "Alphabetical index of the 421 authors" — and is printed verbatim.
/// Null where the source wrote nothing; carina never invents a count.
@immutable
class CatalogCrumb {
  /// Holds one level of a trail.
  const CatalogCrumb({required this.url, required this.title, this.summary});

  /// The address that produced this level.
  final String url;

  /// The source's own title for this level.
  final String title;

  /// The source's own note on the row that led here, or null.
  final String? summary;

  @override
  bool operator ==(Object other) =>
      other is CatalogCrumb &&
      other.url == url &&
      other.title == title &&
      other.summary == summary;

  @override
  int get hashCode => Object.hash(url, title, summary);

  @override
  String toString() => 'CatalogCrumb($url, title: $title, summary: $summary)';
}
