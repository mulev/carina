import 'package:xml/xml.dart';

/// A catalog's own search service, as the catalog describes it.
///
/// [template] always carries a literal `{searchTerms}` and always points at
/// the catalog's own address: an OpenSearch description may name any scheme
/// and any host it likes — one recorded catalog names a mobile host that
/// appears in none of its own feeds. Only the path and the query are adopted.
class OpdsSearchTemplate {
  /// Holds one described search service.
  const OpdsSearchTemplate({required this.template, required this.examples});

  /// The catalog's search address with `{searchTerms}` left in it.
  final String template;

  /// The queries the catalog publishes as examples, in its own words and its
  /// own order. Never translated. Empty where it published none.
  final List<String> examples;

  /// `{searchTerms}` is not a legal URI character sequence, so the placeholder
  /// is swapped for a parseable sentinel across the parse and put back after.
  static const _placeholder = '{searchTerms}';
  static const _sentinel = 'carinasearchterms';

  /// Reads an OpenSearch description document, or answers null when it names
  /// no search this catalog may be asked.
  static OpdsSearchTemplate? fromDescription(String xml, Uri catalogUri) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(xml);
    } on XmlException {
      return null;
    }

    final root = doc.rootElement;
    if (root.name.local != 'OpenSearchDescription') return null;

    // Only an Atom endpoint is a catalog. A web page and a suggestions
    // service are neither of them a feed this parser can read.
    String? raw;
    for (final url in root.findElements('Url')) {
      final type = url.getAttribute('type') ?? '';
      if (!type.contains('atom+xml')) continue;
      final candidate = url.getAttribute('template');
      if (candidate != null && candidate.contains(_placeholder)) {
        raw = candidate;
        break;
      }
    }
    if (raw == null) return null;

    final template = reconcile(raw, catalogUri);
    if (template == null) return null;

    return OpdsSearchTemplate(
      template: template,
      examples: root
          .findElements('Query')
          .where((q) => q.getAttribute('role') == 'example')
          .map((q) => q.getAttribute('searchTerms') ?? '')
          .where((t) => t.isNotEmpty)
          .toList(),
    );
  }

  /// Adopts [raw]'s path and query under [catalogUri]'s scheme and authority.
  ///
  /// Returns null when [raw] names a host unrelated to the catalog: the path
  /// of a stranger's search service is not this catalog's to use.
  static String? reconcile(String raw, Uri catalogUri) {
    final Uri parsed;
    try {
      parsed = Uri.parse(raw.replaceAll(_placeholder, _sentinel));
    } on FormatException {
      return null;
    }

    if (parsed.hasAuthority && !_sameCatalog(parsed.host, catalogUri.host)) {
      return null;
    }

    // Built rather than `catalogUri.replace`d: `replace` keeps the catalog's
    // own query when the template carries none, which would send a search to
    // the front page's address with the front page's parameters.
    final resolved = Uri(
      scheme: catalogUri.scheme,
      host: catalogUri.host,
      port: catalogUri.hasPort ? catalogUri.port : null,
      path: parsed.path,
      query: parsed.hasQuery ? parsed.query : null,
    );
    return resolved.toString().replaceAll(_sentinel, _placeholder);
  }

  /// True when the two hosts are the same machine or two names of the same
  /// site. Compares the last two labels, which is wrong for a registry like
  /// `co.uk` — and harmless, because the authority is discarded either way:
  /// this test only decides whether a path is worth adopting at all.
  static bool _sameCatalog(String a, String b) {
    if (a.isEmpty || a == b) return true;
    String tail(String host) {
      final parts = host.split('.');
      return parts.length <= 2
          ? host
          : parts.sublist(parts.length - 2).join('.');
    }

    return tail(a.toLowerCase()) == tail(b.toLowerCase());
  }

  /// [template] with [terms] percent-encoded into its `{searchTerms}` slot.
  Uri expand(String terms) => Uri.parse(
    template.replaceAll(_placeholder, Uri.encodeQueryComponent(terms)),
  );
}
