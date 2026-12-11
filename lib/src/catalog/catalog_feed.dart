import 'catalog_entry.dart';
import 'catalog_link.dart';

/// One response: what the source called it, the rows in it, and the ways on
/// from it.
class CatalogFeed {
  /// Holds one response exactly as the source wrote it.
  const CatalogFeed({
    required this.id,
    required this.title,
    required this.entries,
    required this.links,
    this.author,
    this.subtitle,
    this.icon,
    this.updated,
  });

  /// The source's own identity for this response.
  final String id;

  /// The source's own words for this response. Printed verbatim by the trail.
  final String title;

  /// The rows, in the order the source listed them. Carina never sorts them.
  final List<CatalogEntry> entries;

  /// Every link the source published on the response itself.
  final List<CatalogLink> links;

  /// Who the source credits for this response, or null.
  final String? author;

  /// The source's own second line, or null.
  final String? subtitle;

  /// Artwork for the response itself, or null.
  final String? icon;

  /// When the source last changed this response, or null.
  final DateTime? updated;

  /// The four relations that say where a page sits in its chain. Only the
  /// newest page can speak for them.
  static const Set<CatalogLinkRel> _pagingRels = {
    CatalogLinkRel.next,
    CatalogLinkRel.previous,
    CatalogLinkRel.first,
    CatalogLinkRel.last,
  };

  /// The link to the page after this one, or null.
  CatalogLink? get nextLink => _firstWithRel(CatalogLinkRel.next);

  /// The link that says where a query goes, or null.
  CatalogLink? get searchLink => _firstWithRel(CatalogLinkRel.search);

  /// True when there is a page after this one.
  bool get hasNext => nextLink != null;

  /// True when this response says where a query goes.
  bool get hasSearch => searchLink != null;

  CatalogLink? _firstWithRel(CatalogLinkRel rel) {
    for (final link in links) {
      if (link.rel == rel) return link;
    }
    return null;
  }

  /// True when this response is a source saying "nothing matched" — one row
  /// whose only way forward is the source's own front page.
  ///
  /// Both addresses are absolute by the time a source hands them over, so this
  /// compares addresses and never reads the sentence: the title is the
  /// source's own words in the source's own language.
  ///
  /// [holdsItem] is the app's own reading of the one row. A row the app can
  /// open is a result, however the source related it; a row offering only
  /// files this app cannot take is not, and a relation test would call that
  /// an ordinary list of one.
  bool saysNothingFound({required CatalogEntryPredicate holdsItem}) {
    if (entries.length != 1) return false;
    final starts = [
      for (final link in links)
        if (link.rel == CatalogLinkRel.start) link,
    ];
    if (starts.isEmpty) return false;
    final only = entries.single;
    if (holdsItem(only)) return false;
    final targets = [
      for (final link in only.links)
        if (link.rel == CatalogLinkRel.subsection) link,
    ];
    return targets.isNotEmpty &&
        targets.every((link) => link.href == starts.first.href);
  }

  /// This response with [page]'s rows appended.
  ///
  /// Every link outside the paging family is kept as this response declared
  /// it, so a source that omits the search relation from page two does not
  /// make the search field disappear mid-list, and the merged response still
  /// names itself page one. The paging family is taken from [page] alone: the
  /// chain advances one page at a time, ends when the last page omits a next
  /// link, and the other three are kept rather than dropped.
  CatalogFeed appendPage(CatalogFeed page) => CatalogFeed(
    id: id,
    title: title,
    entries: [...entries, ...page.entries],
    links: [
      for (final link in links)
        if (!_pagingRels.contains(link.rel)) link,
      for (final link in page.links)
        if (_pagingRels.contains(link.rel)) link,
    ],
    author: author,
    subtitle: subtitle,
    icon: icon,
    updated: updated,
  );

  /// Every way out this response carries, de-duplicated by address.
  ///
  /// A source that serves one work as two rows repeats the same related links
  /// on each, so the raw count doubles. First occurrence wins, which keeps the
  /// source's own order.
  List<CatalogLink> get waysOut {
    final seen = <String>{};
    return [
      for (final entry in entries)
        for (final link in entry.relatedLinks)
          if (seen.add(link.href)) link,
    ];
  }

  /// This response's own page on the source's website, or null where the
  /// source published none.
  ///
  /// The one address worth handing a browser: a source whose terms ask for a
  /// credit asks for it to point at the item's landing page rather than at the
  /// files behind it. Sources publish it on the response, never on a row,
  /// which is why this getter lives here.
  ///
  /// The address is never assembled — a source that says nothing gets no link
  /// invented for it. An alternate relation also carries the machine-readable
  /// edition of a response, so the media type decides; an inlined document
  /// passes a scheme test but is not a page to visit.
  String? get landingPage {
    for (final link in links) {
      if (link.rel != CatalogLinkRel.alternate) continue;
      if (!(link.type?.contains('text/html') ?? false)) continue;
      final uri = Uri.tryParse(link.href);
      if (uri != null && (uri.isScheme('http') || uri.isScheme('https'))) {
        return link.href;
      }
    }
    return null;
  }
}
