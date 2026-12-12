import 'catalog_link.dart';
import 'catalog_subject.dart';

/// Answers a yes-or-no question about one row of a response.
///
/// Carina asks two of them and answers neither itself: whether a row is an
/// item the app could acquire, and which of the app's kinds a row declares.
/// Both are format questions, and a framework that answered them would be
/// shipping the format table this one exists to leave to the app.
typedef CatalogEntryPredicate = bool Function(CatalogEntry entry);

/// Which of the app's declared kinds one row says it is, as kind ids.
///
/// Empty where the row says nothing — on a source whose files live on pages
/// of their own that is every row, and "no acquisition link" is a fact about
/// where the links live, never about what the item is. An app resolves it
/// through its own [ItemKindRegistry]; carina only asks.
typedef CatalogEntryKinds = Set<String> Function(CatalogEntry entry);

/// The default answer to "is this row an item": it offers a file.
///
/// True for every row that carries an acquisition link, which is the only
/// signal available without reading a media type. A source whose files live
/// one level down — on a page of their own — answers false here for every row,
/// so an app browsing one supplies its own predicate.
bool entryOffersAcquisition(CatalogEntry entry) =>
    entry.acquisitionLinks.isNotEmpty;

/// One row of a response, and the links that row carries.
class CatalogEntry {
  /// Holds one row exactly as the source wrote it.
  const CatalogEntry({
    required this.id,
    required this.title,
    required this.links,
    this.author,
    this.summary,
    this.descriptionMarkup,
    this.descriptionDetailsMarkup,
    this.updated,
    this.subjects = const [],
    this.language,
    this.mergedMembers = const [],
  });

  /// The source's own identity for this row. Carina compares it and keys on
  /// it; nothing is parsed out of it.
  final String id;

  /// The source's own words for this row.
  final String title;

  /// Every link the source published on this row, in the order it listed them.
  final List<CatalogLink> links;

  /// Who the source credits, or null.
  final String? author;

  /// The source's plain-text note on this row, or null.
  final String? summary;

  /// The description exactly as the source marked it up — paragraphs, inline
  /// links and all — or null where the source sent plain text, in which case
  /// [summary] already carries everything there is.
  final String? descriptionMarkup;

  /// The rest of what the source filed in the description block — everything
  /// [descriptionMarkup] is not. Null where the source filed nothing but the
  /// summary; and where it wrote no summary at all, this carries the whole
  /// block and [descriptionMarkup] is the null one.
  final String? descriptionDetailsMarkup;

  /// When the source last changed this row, or null.
  final DateTime? updated;

  /// The categories the source filed this row under, as it wrote them.
  final List<CatalogSubject> subjects;

  /// The language code this row declares, or null where it declares none.
  final String? language;

  /// Sibling rows folded into this one when it represents several editions of
  /// the same work. Empty for a standalone row. The representative keeps its
  /// own identity; members carry the other editions, whose files a detail
  /// fetch unions onto one page.
  final List<CatalogEntry> mergedMembers;

  /// The labels of the categories that name what this item is about.
  ///
  /// Shelving apparatus never reaches a chip or a heading, which is what
  /// [CatalogSubject.isSubject] decides.
  List<String> get subjectLabels => [
    for (final subject in subjects)
      if (subject.isSubject) subject.displayLabel,
  ];

  /// The first artwork link, thumbnail or full size, or null where the source
  /// published neither.
  String? get coverUrl {
    for (final link in links) {
      if (link.rel == CatalogLinkRel.image ||
          link.rel == CatalogLinkRel.thumbnail) {
        return link.href;
      }
    }
    return null;
  }

  /// Every link the source offers this entry's files under, in the order it
  /// listed them.
  ///
  /// Variants are never collapsed: a source that publishes three editions
  /// published three, and hiding two is lying about the item. Which one an app
  /// would take is the app's answer.
  List<CatalogLink> get acquisitionLinks => [
    for (final link in links)
      if (link.isAcquisition) link,
  ];

  /// The link that makes this row a folder — the first whose relation or media
  /// type says it leads to another level. Null when the row is not a folder.
  CatalogLink? get navigationLink {
    for (final link in links) {
      if (link.isNavigation) return link;
    }
    return null;
  }

  /// True when this row leads to another level.
  bool get isNavigationEntry => navigationLink != null;

  /// The source's own ways out of this row: author shelves, subjects and
  /// curated levels, in the order it listed them, with the titles it gave
  /// them.
  ///
  /// A way out with no title is skipped — the row has nothing to draw and the
  /// trail crumb nothing to say.
  List<CatalogLink> get relatedLinks => [
    for (final link in links)
      if (link.rel == CatalogLinkRel.related &&
          (link.title?.trim().isNotEmpty ?? false))
        link,
  ];

  /// The way out the source published for [subject], or null.
  ///
  /// Matched by the subject's own term appearing in the link's title, which is
  /// how a source that publishes both writes them. Apparatus never matches. A
  /// source that titles its related links some other way yields no match and
  /// the chip stays decorative — the rule never invents a destination.
  CatalogLink? wayOutFor(CatalogSubject subject) {
    if (!subject.isSubject) return null;
    final needle = subject.term.trim();
    if (needle.isEmpty) return null;
    for (final link in relatedLinks) {
      if (link.title!.contains(needle)) return link;
    }
    return null;
  }

  /// True when [navigationLink] stays on the origin that served [sourceUrl].
  ///
  /// Scheme, host and port must all match. A folder that fails this is still a
  /// folder to the source, but it is a web page to us: a source that lists its
  /// social accounts and an encyclopaedia entry as browse rows declares them
  /// the same way it declares a shelf, and fetching one costs a request that
  /// answers with a web page.
  bool opensInSource(String sourceUrl) {
    final link = navigationLink;
    if (link == null) return false;
    final target = Uri.tryParse(link.href);
    final origin = Uri.tryParse(sourceUrl);
    if (target == null || origin == null) return false;
    return target.scheme == origin.scheme &&
        target.host == origin.host &&
        target.port == origin.port;
  }

  /// This entry with [links] in place of its own, every other field carried
  /// over. The one way to add another edition's files to a row without
  /// re-listing — and silently dropping — the rest of what the source said.
  ///
  /// [id] replaces this entry's own. A detail response gives an item a second
  /// identity, and an acquisition is tracked by the id of the row it started
  /// from, so the page a row opens keeps the row's.
  CatalogEntry withLinks(List<CatalogLink> links, {String? id}) => CatalogEntry(
    id: id ?? this.id,
    title: title,
    links: links,
    author: author,
    summary: summary,
    descriptionMarkup: descriptionMarkup,
    descriptionDetailsMarkup: descriptionDetailsMarkup,
    updated: updated,
    subjects: subjects,
    language: language,
    mergedMembers: mergedMembers,
  );
}
