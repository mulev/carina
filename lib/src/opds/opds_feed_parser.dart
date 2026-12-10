import 'package:xml/xml.dart';

import '../catalog/catalog_entry.dart';
import '../catalog/catalog_feed.dart';
import '../catalog/catalog_link.dart';
import '../catalog/catalog_subject.dart';
import 'opds_entry_dialect.dart';
import 'opds_language_names.dart';
import 'opds_subject_vocabulary.dart';

/// Reads one OPDS Atom document into a [CatalogFeed].
///
/// One parser serves every catalog. The rules only one catalog needs live
/// behind [OpdsEntryDialect], chosen from that catalog's record — never from
/// the address the feed arrived from.
class OpdsFeedParser {
  /// Reads every entry with [dialect].
  const OpdsFeedParser({required this._dialect});

  /// How this catalog spells the fields Atom leaves to it. Chosen once, from
  /// the catalog's record, and applied to every entry without a question asked
  /// about which catalog this is.
  final OpdsEntryDialect _dialect;

  /// One document, read whole.
  ///
  /// [baseUrl] is the address it arrived from: every relative href resolves
  /// against it.
  CatalogFeed parse(String xmlString, String baseUrl) {
    final document = XmlDocument.parse(xmlString);
    final feed = document.rootElement;

    final id = _getText(feed, 'id') ?? baseUrl;
    final title = _getText(feed, 'title') ?? 'Untitled';
    final author = _dialect
        .readAuthor(
          authorName: _authorName(feed),
          content: _getText(feed, 'content'),
        )
        .author;

    return CatalogFeed(
      id: id,
      title: title,
      author: author,
      subtitle: _getText(feed, 'subtitle'),
      updated: _getDateTime(_getText(feed, 'updated')),
      links: _parseLinks(feed, baseUrl),
      entries: feed
          .findElements('entry')
          .map((e) => _parseEntry(e, baseUrl))
          .toList(),
    );
  }

  CatalogEntry _parseEntry(XmlElement entry, String baseUrl) {
    final title = _dialect.readTitle(_getText(entry, 'title') ?? 'Untitled');
    final content = _getText(entry, 'content');
    final author = _dialect.readAuthor(
      authorName: _authorName(entry),
      content: content,
    );

    final markup = _descriptionMarkup(entry, baseUrl);
    // Which part of a description is the entry's own summary is a question
    // only the catalog that wrote it can answer.
    final description = markup == null
        ? const OpdsDescriptionReading()
        : _dialect.splitDescription(markup);

    return CatalogEntry(
      id: _getText(entry, 'id') ?? '',
      title: title.title,
      author: author.author,
      // When the description was where the author came from, it is not also
      // the summary.
      // The plain-text fallback is for a catalog that sent no markup at all.
      // Where the dialect split a block, the same words are already on the
      // page in their proper halves, and falling back to them would print the
      // apparatus a second time as prose.
      summary:
          _getText(entry, 'summary') ??
          (author.contentIsAuthor || description.details != null
              ? null
              : content),
      descriptionMarkup: description.lead,
      descriptionDetailsMarkup: description.details,
      updated: _getDateTime(_getText(entry, 'updated')),
      links: _parseLinks(entry, baseUrl),
      subjects: _parseSubjects(entry),
      // The entry's own element wins; the title suffix is the fallback, and
      // only one catalog's dialect produces one.
      language: _parseLanguage(entry) ?? title.languageCode,
    );
  }

  /// The description's own markup, with every relative href resolved, or null
  /// when the catalog sent plain text — in which case [CatalogEntry.summary]
  /// already carries everything there is.
  ///
  /// One catalog sends `type="xhtml"` with paragraphs and anchors, another
  /// `type="text/html"` with `<strong>` and `<br/>`. Both are markup; only
  /// `type="text"` (and a missing type) is plain.
  String? _descriptionMarkup(XmlElement entry, String baseUrl) {
    final element = entry.getElement('summary') ?? entry.getElement('content');
    if (element == null) return null;
    final type = element.getAttribute('type') ?? 'text';
    if (type == 'text') return null;
    for (final anchor in element.findAllElements('a')) {
      final href = _resolveUrl(anchor.getAttribute('href'), baseUrl);
      if (href != null) anchor.setAttribute('href', href);
    }
    final markup = element.innerXml.trim();
    return markup.isEmpty ? null : markup;
  }

  /// The name under `<author><name>`, or null when the element names no
  /// author at all.
  ///
  /// What a catalog does when that element says nothing is its dialect's
  /// business, not this parser's.
  String? _authorName(XmlElement element) {
    final authors = element.findElements('author');
    return authors.isEmpty ? null : _getText(authors.first, 'name');
  }

  /// The entry's language code, however the catalog spells the element —
  /// `<dc:language>`, `<dcterms:language>`, a prefix-less `<language>`, or one
  /// bound to a namespace URI by a default `xmlns`. All four are the same
  /// local name, so matching the local name reads every spelling. It is
  /// matched by hand because the wildcard argument to `findElements` is
  /// `namespace:` in xml 6 and `namespaceUri:` in xml 7, and carina takes
  /// either.
  ///
  /// The first code [OpdsLanguageNames] recognises wins, not the first
  /// element: a feed may carry two spellings and only one usable value.
  String? _parseLanguage(XmlElement entry) {
    for (final element in entry.childElements.where(
      (e) => e.localName == 'language',
    )) {
      final code = element.innerText.trim().toLowerCase();
      if (OpdsLanguageNames.codes.contains(code)) return code;
    }
    return null;
  }

  List<CatalogLink> _parseLinks(XmlElement parent, String baseUrl) {
    final links = <CatalogLink>[];
    for (final link in parent.findElements('link')) {
      final href = _resolveUrl(link.getAttribute('href'), baseUrl);
      // A link with no address this app can open cannot be drawn, so it never
      // reaches a widget: dropping it here spares every reader of `links` —
      // the cover, the acquisition, the trail, the ways out — the same guard.
      if (href == null) continue;

      // `int.tryParse`, not `int.parse`: a catalog that writes
      // `length="24,836,548"` must not take the whole feed down with it.
      links.add(
        CatalogLink(
          href: href,
          type: link.getAttribute('type'),
          rel: _parseRel(link.getAttribute('rel') ?? ''),
          title: link.getAttribute('title'),
          length: int.tryParse(link.getAttribute('length') ?? ''),
        ),
      );
    }
    return links;
  }

  CatalogLinkRel _parseRel(String rel) {
    if (rel.contains('acquisition/open-access')) {
      return CatalogLinkRel.acquisitionOpenAccess;
    }
    if (rel.contains('acquisition/buy')) return CatalogLinkRel.acquisitionBuy;
    if (rel.contains('acquisition/sample')) {
      return CatalogLinkRel.acquisitionSample;
    }
    if (rel.contains('acquisition')) return CatalogLinkRel.acquisition;
    if (rel.contains('image/thumbnail')) return CatalogLinkRel.thumbnail;
    if (rel.contains('image')) return CatalogLinkRel.image;
    // `contains` covers both the bare word and the full specification URI; the
    // acquisition and image tests above already claim every rel that could
    // otherwise collide.
    if (rel.contains('subsection')) return CatalogLinkRel.subsection;
    if (rel.contains('collection')) return CatalogLinkRel.collection;
    if (rel.contains('related')) return CatalogLinkRel.related;
    if (rel == 'alternate') return CatalogLinkRel.alternate;
    if (rel == 'search') return CatalogLinkRel.search;
    if (rel == 'start') return CatalogLinkRel.start;
    if (rel == 'next') return CatalogLinkRel.next;
    // `previous` is the spelling in the recordings; `prev` is what the OPDS
    // catalogue specification and several COPS forks write.
    if (rel == 'previous' || rel == 'prev') return CatalogLinkRel.previous;
    if (rel == 'first') return CatalogLinkRel.first;
    if (rel == 'last') return CatalogLinkRel.last;
    return CatalogLinkRel.other;
  }

  String? _getText(XmlElement parent, String name) {
    final elements = parent.findElements(name);
    if (elements.isEmpty) return null;
    return elements.first.innerText.trim();
  }

  List<CatalogSubject> _parseSubjects(XmlElement entry) => entry
      .findElements('category')
      .map((c) {
        final scheme = c.getAttribute('scheme');
        return CatalogSubject(
          term: c.getAttribute('term') ?? '',
          label: c.getAttribute('label'),
          scheme: scheme,
          isSubject: OpdsSubjectVocabulary.isSubject(scheme),
        );
      })
      .where((c) => c.displayLabel.isNotEmpty)
      .toList();

  DateTime? _getDateTime(String? dateStr) {
    if (dateStr == null) return null;
    try {
      return DateTime.parse(dateStr);
    } on FormatException {
      return null;
    }
  }

  /// An address this app can open for [href], or null when the catalog gave
  /// none: a missing or empty attribute, a value no [Uri] can be made of, or
  /// an absolute address in a scheme nothing here can follow.
  ///
  /// Three schemes are openable. `http` and `https` are fetched; `data` is a
  /// thumbnail a catalog inlined in the feed, which an image widget decodes
  /// without a request. Anything else — `mailto:`, `ftp:`, and the
  /// `httpfoo:/x` a `startsWith('http')` test used to wave through — is an
  /// address no screen in this app can act on, so the link never reaches a
  /// widget. [Uri.isScheme] ignores case, so `HTTPS://…` still passes.
  String? _resolveUrl(String? href, String baseUrl) {
    final raw = href?.trim();
    if (raw == null || raw.isEmpty) return null;
    final parsed = Uri.tryParse(raw);
    if (parsed == null) return null;
    if (parsed.hasScheme) {
      final openable =
          parsed.isScheme('http') ||
          parsed.isScheme('https') ||
          parsed.isScheme('data');
      return openable ? raw : null;
    }
    return Uri.tryParse(baseUrl)?.resolve(raw).toString();
  }
}
