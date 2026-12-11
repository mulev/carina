import 'package:flutter/foundation.dart';

/// What one link on a response is for.
///
/// Seventeen relations, which is every one a feed of items has been seen to
/// publish. A relation the source names and carina does not recognise arrives
/// as [CatalogLinkRel.other] rather than being dropped: the row still draws,
/// and nothing is invented about it.
enum CatalogLinkRel {
  /// A file this entry offers, on whatever terms the source sets.
  acquisition,

  /// A file offered with no further condition.
  acquisitionOpenAccess,

  /// A file offered for money.
  acquisitionBuy,

  /// A part of the item, offered as a taste of it.
  acquisitionSample,

  /// Full-size artwork for the entry.
  image,

  /// Small artwork for the entry.
  thumbnail,

  /// Another level under this one.
  subsection,

  /// A level that gathers entries from elsewhere.
  collection,

  /// A level the source published beside this entry.
  related,

  /// The same thing in another form.
  alternate,

  /// Where a query goes.
  search,

  /// The source's own front page.
  start,

  /// The page after this one.
  next,

  /// The page before this one.
  previous,

  /// The first page of this chain.
  first,

  /// The last page of this chain.
  last,

  /// A relation carina does not recognise.
  other,
}

/// One link a source published, and the relation it published it under.
@immutable
class CatalogLink {
  /// Holds one link exactly as the source wrote it.
  const CatalogLink({
    required this.href,
    required this.rel,
    this.type,
    this.title,
    this.length,
  });

  /// The address, already absolute by the time a source hands it over.
  final String href;

  /// What the source said this link is for.
  final CatalogLinkRel rel;

  /// The media type the source declared, or null where it declared none.
  /// Carina never reads it as a format — only the app's kind registry does.
  final String? type;

  /// The source's own words for this link, or null.
  final String? title;

  /// Byte size the source published for this file, or null where it published
  /// none. Never inferred and never a placeholder — a source that does not say
  /// is rendered without a size.
  final int? length;

  /// The four relations that offer a file.
  static const Set<CatalogLinkRel> _acquisitionRels = {
    CatalogLinkRel.acquisition,
    CatalogLinkRel.acquisitionOpenAccess,
    CatalogLinkRel.acquisitionBuy,
    CatalogLinkRel.acquisitionSample,
  };

  /// True when this link offers a file, by relation alone.
  ///
  /// Which of several offers an app would take is the app's answer, decided
  /// from its own kinds — carina ships no preference between media types and
  /// never collapses the variants a source published.
  bool get isAcquisition => _acquisitionRels.contains(rel);

  /// True when this link leads to another level.
  ///
  /// Two independent signals, because sources send one or the other and not
  /// always both: a navigating relation, or a media type declaring
  /// `kind=navigation`. Whole libraries publish browse rows carrying only the
  /// media type — no relation attribute at all — which is why the relation
  /// test alone is not enough. Whitespace is stripped first, so
  /// `; kind=navigation` and `;kind=navigation` are one declaration.
  bool get isNavigation =>
      rel == CatalogLinkRel.subsection ||
      rel == CatalogLinkRel.collection ||
      rel == CatalogLinkRel.related ||
      (type?.replaceAll(' ', '').contains('kind=navigation') ?? false);
}
