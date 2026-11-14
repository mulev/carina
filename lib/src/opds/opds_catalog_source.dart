import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../catalog/catalog_capabilities.dart';
import '../catalog/catalog_entry.dart';
import '../catalog/catalog_feed.dart';
import '../catalog/catalog_fetch_error.dart';
import '../catalog/catalog_source.dart';
import '../services/http_service.dart';
import '../utils/carina_logger.dart';
import 'gutenberg_entry_dialect.dart';
import 'opds_entry_dialect.dart';
import 'opds_parse_isolate.dart';
import 'opds_search_template.dart';

/// One response read: what the source sent, and which dialect read it.
///
/// Both answers come out of one request, and both are cached, so a probe
/// behind a fetch knows the dialect without re-parsing the body.
typedef _Read = ({CatalogFeed feed, String dialect});

/// Answers a [CatalogSource] request by fetching and parsing OPDS.
///
/// Holds no record of its own: the caller passes the record in and stores what
/// [probe] returns, which is what keeps persistence out of this facet.
class OpdsCatalogSource implements CatalogSource {
  /// Builds a source over [http], reading feeds with [dialects].
  ///
  /// [http] defaults to the app-wide service; a test passes one over a mock
  /// client. [cacheTtl] bounds how long a parsed feed answers without a
  /// request. [kindsOf] is the app reading a row's kinds, without which a
  /// record can never learn what a source holds.
  OpdsCatalogSource({
    HttpService? http,
    this._dialects = defaultDialects,
    this._cacheTtl = _defaultCacheTtl,
    this.kindsOf = _noKinds,
    this.onCapabilitiesRefreshed,
  }) : _http = http ?? HttpService.instance;

  /// What a row declares itself to be, in the app's own kind ids.
  ///
  /// Carina has no registry to resolve one with, so an app that keeps records
  /// passes its own reader and the record widens as the source is browsed;
  /// the default answers nothing, and a record then only ever learns the
  /// languages, the dialect and the way in.
  final CatalogEntryKinds kindsOf;

  static Set<String> _noKinds(CatalogEntry entry) => const {};

  /// Called with a record the app should store for [address].
  ///
  /// Two things reach it: a successful fetch that widened the record it was
  /// given, and a probe that could answer everything it asked. A catalog that
  /// gains a language, a kind or a dialect is otherwise only learned about at
  /// add time, so a filter the source does offer is never offered to the
  /// user. The app decides whether the address names a catalog it saved — a
  /// sub-page fetch reaches here too, and writing that record would store a
  /// page as if it were a catalog.
  final void Function(Uri address, CatalogCapabilities refreshed)?
  onCapabilitiesRefreshed;

  /// The dialects carina ships, by the key a record stores in
  /// [CatalogCapabilities.sourceDialect].
  ///
  /// An app that browses a catalog with quirks of its own passes this map plus
  /// its own entry — override tier 3.
  static const Map<String, OpdsEntryDialect> defaultDialects = {
    'standard': StandardEntryDialect(),
    'gutenberg': GutenbergEntryDialect(),
  };

  static const _defaultCacheTtl = Duration(minutes: 5);
  static const _maxFeedFetchAttempts = 3;

  /// How long a request made before any record exists may take — the same 12
  /// seconds `CatalogCapabilities.stranger` names. `probe` and the description
  /// fetch behind it both run before a caller has a record to name one in.
  static const _strangerTimeout = Duration(seconds: 12);

  /// Ceiling on parsed feeds kept in memory. A trail plus its loaded pages is
  /// a handful of addresses; this is a memory bound, not a correctness knob.
  static const _maxCachedFeeds = 32;

  static const _opdsHeaders = {
    'Accept': 'application/atom+xml, application/xml, text/xml, */*',
  };

  final HttpService _http;
  final Map<String, OpdsEntryDialect> _dialects;
  final Duration _cacheTtl;
  final Map<String, ({_Read read, DateTime fetchedAt})> _cache = {};

  /// The feed fetches that have gone out and not yet answered, by address.
  final Map<String, Future<_Read>> _inFlight = {};

  @override
  Future<CatalogFeed> fetch(
    Uri address, {
    CatalogCapabilities caps = CatalogCapabilities.stranger,
  }) async => (await _read(address, caps)).feed;

  /// The response at [address] and the dialect that read it, from the cache,
  /// from the request already in flight, or from a request of its own.
  ///
  /// Both callers come through here, so a probe behind a root fetch re-reads
  /// the parse that fetch paid for, and a fetch behind a probe does the same:
  /// a cold open asks for the root once whichever of the two asks first.
  Future<_Read> _read(Uri address, CatalogCapabilities caps) async {
    final url = address.toString();
    final cached = _cache[url];
    if (cached != null &&
        DateTime.now().difference(cached.fetchedAt) < _cacheTtl) {
      return cached.read;
    }

    // One request per address at a time. A cover walk may ask a row's page for
    // its cover while the reader is opening that same row, and the cache only
    // closes that window once the first answer is back.
    final running = _inFlight[url];
    if (running != null) return running;
    final run = _fetch(address, caps);
    _inFlight[url] = run;
    try {
      return await run;
    } finally {
      _inFlight.remove(url);
    }
  }

  /// What [root] can be asked, starting from [caps].
  ///
  /// A caller that already holds a record passes it, and the request goes out
  /// on that record's timeout and dialect: the answer is then that record
  /// widened — its way in, its language token, its kinds and its recorded
  /// timeout all survive. The default is a caller holding no record, whose
  /// answer describes a stranger.
  @override
  Future<CatalogCapabilities> probe(
    Uri root, {
    CatalogCapabilities caps = CatalogCapabilities.stranger,
  }) async {
    final (:feed, :dialect) = await _read(root, caps);
    // Kinds are read with the app's own reader, which a source that keeps no
    // records leaves unset; `kindsAreRecorded` stays false either way, so an
    // absent kind still means "not yet seen".
    final refreshed = caps.refreshedFrom(
      feed,
      kindsOf: kindsOf,
      parsedWith: dialect,
    );
    final search = await _searchTemplate(feed, root);
    final template = search.template;
    final record = template == null
        ? refreshed
        : refreshed.copyWith(
            searchTemplate: template.template,
            searchExamples: template.examples,
          );
    // A catalog that advertised a search this probe could not resolve is a
    // question still open, not an answer: recording it would say "no search"
    // for ever over one unreachable moment.
    if (search.answered) onCapabilitiesRefreshed?.call(root, record);
    return record;
  }

  @override
  Future<CatalogFeed> search(
    String terms, {
    required CatalogCapabilities caps,
  }) async {
    final template = ArgumentError.checkNotNull(
      caps.searchTemplate,
      'caps.searchTemplate',
    );
    return fetch(
      OpdsSearchTemplate(template: template, examples: const []).expand(terms),
      caps: caps,
    );
  }

  Future<_Read> _fetch(Uri address, CatalogCapabilities caps) async {
    final url = address.toString();
    final (feed, dialect) = await _parse(
      await _body(address, address, timeout: caps.requestTimeout),
      url,
      caps.sourceDialect,
    );
    final read = (feed: feed, dialect: dialect);
    _cache[url] = (read: read, fetchedAt: DateTime.now());
    // Dart maps keep insertion order, so the first key is the oldest write.
    if (_cache.length > _maxCachedFeeds) _cache.remove(_cache.keys.first);
    _refresh(address, caps, feed, dialect);
    return read;
  }

  /// Hands the app a widened record, if this response widened one.
  ///
  /// Only for a fetch the caller gave a record to. A fetch that passed none
  /// is working from [CatalogCapabilities.stranger], and what one response
  /// proves about a stranger is not a widening of the app's record — writing
  /// it would replace a record carrying a search template and a way in with
  /// one carrying neither.
  void _refresh(
    Uri address,
    CatalogCapabilities caps,
    CatalogFeed feed,
    String dialect,
  ) {
    final listener = onCapabilitiesRefreshed;
    if (listener == null) return;
    if (identical(caps, CatalogCapabilities.stranger)) return;
    final next = caps.refreshedFrom(
      feed,
      kindsOf: kindsOf,
      parsedWith: dialect,
    );
    if (next.encode() == caps.encode()) return;
    listener(address, next);
  }

  /// The body at [address], or the ending its status and transport gave.
  ///
  /// [reported] is the address a failure is reported under, which is the one
  /// the caller asked about rather than the document this request fetched.
  Future<String> _body(
    Uri address,
    Uri reported, {
    required Duration timeout,
  }) async {
    final http.Response response;
    try {
      response = await _http.get(
        address,
        headers: _opdsHeaders,
        timeout: timeout,
        maxAttempts: _maxFeedFetchAttempts,
      );
    } on http.ClientException {
      throw CatalogNetworkError(reported.toString());
    }
    if (response.statusCode != 200) {
      throw CatalogFetchError.fromStatus(
        response.statusCode,
        reported.toString(),
      );
    }
    return response.body;
  }

  /// Parses [body] with the dialect [key] names, and on failure once more with
  /// every other registered dialect, reporting which one worked.
  ///
  /// A record can be wrong — a catalog changes, a record was seeded by hand —
  /// and re-deriving costs one extra parse on the failure, where sniffing the
  /// catalog would cost one on every single response.
  Future<(CatalogFeed, String)> _parse(
    String body,
    String url,
    String? key,
  ) async {
    final ordered = [
      if (key != null && _dialects.containsKey(key)) key,
      ..._dialects.keys.where((k) => k != key),
    ];
    for (final candidate in ordered) {
      try {
        final feed = await compute(
          parseOpdsFeed,
          OpdsFeedParseRequest(
            body: body,
            url: url,
            dialect: _dialects[candidate]!,
          ),
          debugLabel: 'parseOpdsFeed',
        );
        return (feed, candidate);
      } on Object catch (error) {
        CarinaLogger.debug(
          'Parse as $candidate failed — $error',
          channel: 'OPDS',
        );
      }
    }
    throw CatalogUnreadableResponseError(url);
  }

  /// The catalog's search service: the feed's own search link, read inline
  /// when it already carries `{searchTerms}` and fetched as a description
  /// document when it does not.
  ///
  /// Any failure to resolve one answers a null template rather than throwing:
  /// a catalog whose description was briefly unreachable is not a failure,
  /// and neither is one that publishes no search at all.
  ///
  /// `answered` tells those two apart. It is false exactly where the catalog
  /// advertised a search this probe could not turn into a template — a
  /// description that would not come, would not parse, or named a stranger's
  /// site — so the caller can leave the question open and ask again, rather
  /// than writing down an answer the catalog never gave.
  Future<({OpdsSearchTemplate? template, bool answered})> _searchTemplate(
    CatalogFeed feed,
    Uri root,
  ) async {
    final link = feed.searchLink;
    if (link == null) return (template: null, answered: true);

    // An inline template is republished by every root fetch, so it is read
    // from the feed rather than fetched: this path makes no request at all.
    if (link.href.contains('{searchTerms}')) {
      final reconciled = OpdsSearchTemplate.reconcile(link.href, root);
      return reconciled == null
          ? (template: null, answered: false)
          : (
              template: OpdsSearchTemplate(
                template: reconciled,
                examples: const [],
              ),
              answered: true,
            );
    }

    final String body;
    try {
      body = await _body(Uri.parse(link.href), root, timeout: _strangerTimeout);
    } on Object {
      return (template: null, answered: false);
    }
    final described = OpdsSearchTemplate.fromDescription(body, root);
    return (template: described, answered: described != null);
  }
}
