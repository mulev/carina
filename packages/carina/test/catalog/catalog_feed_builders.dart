// The hand-written feed builders and the fake source every catalog suite runs
// on. Not a test.
//
// fablum's catalog suites read a recorded response archive; that archive is an
// OPDS artefact and stays with the dialect (Phase 22). Carina's contract is
// protocol-shaped, so its suites build the two or three links a case is about
// and nothing else — which is also why a case reads at a glance.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:carina/items.dart';

import '../helpers/donor_item_kinds.dart';

/// One link, acquisition by default because most cases are about a row that
/// offers something.
CatalogLink catalogLink({
  required String href,
  CatalogLinkRel rel = CatalogLinkRel.acquisitionOpenAccess,
  String? type,
  String? title,
  int? length,
}) =>
    CatalogLink(href: href, rel: rel, type: type, title: title, length: length);

/// A link that leads to another level, by rel.
CatalogLink catalogNavigationLink({required String href, String? title}) =>
    catalogLink(href: href, rel: CatalogLinkRel.subsection, title: title);

/// One row of a response.
CatalogEntry catalogEntry({
  required String id,
  String title = 'An item',
  List<CatalogLink> links = const [],
  String? author,
  String? summary,
  String? descriptionMarkup,
  String? descriptionDetailsMarkup,
  List<CatalogSubject> subjects = const [],
  String? language,
  List<CatalogEntry> mergedMembers = const [],
}) => CatalogEntry(
  id: id,
  title: title,
  links: links,
  author: author,
  summary: summary,
  descriptionMarkup: descriptionMarkup,
  descriptionDetailsMarkup: descriptionDetailsMarkup,
  subjects: subjects,
  language: language,
  mergedMembers: mergedMembers,
);

/// One response.
CatalogFeed catalogFeed({
  String id = 'feed',
  String title = 'A source',
  List<CatalogEntry> entries = const [],
  List<CatalogLink> links = const [],
  String? author,
  String? subtitle,
  String? icon,
}) => CatalogFeed(
  id: id,
  title: title,
  entries: entries,
  links: links,
  author: author,
  subtitle: subtitle,
  icon: icon,
);

/// One subject the source filed a row under.
CatalogSubject catalogSubject(
  String term, {
  String? label,
  String? scheme,
  bool isSubject = true,
}) => CatalogSubject(
  term: term,
  label: label,
  scheme: scheme,
  isSubject: isSubject,
);

/// The app-side answer to "what kind is this row", as an app with fablum's
/// three declared kinds would write it: resolve each link's media type
/// through the registry, and say nothing about a row that declares none.
Set<String> donorKindsOf(CatalogEntry entry) => kindsOfVia(fablumKinds)(entry);

/// The same answer for a registry the test chooses.
CatalogEntryKinds kindsOfVia(ItemKindRegistry registry) =>
    (entry) => {
      for (final link in entry.links)
        if (link.type != null) ?registry.fromMimeType(link.type!)?.id,
    };

/// A source whose every answer the test writes.
///
/// Addresses are matched as the string they were asked for, so a case asserts
/// the address carina composed rather than a normalised form of it.
class FakeCatalogSource implements CatalogSource {
  /// The answer for each address, by the address it is asked for.
  final Map<String, CatalogFeed> feeds = {};

  /// The failure each address answers with, taking precedence over [feeds].
  final Map<String, Object> failures = {};

  /// Addresses whose answer this test holds open, so a case can decide the
  /// order two in-flight requests complete in.
  final Map<String, Completer<CatalogFeed>> pending = {};

  /// Every address asked for, in order, including the ones that failed.
  final List<String> requested = [];

  /// The record each fetch was given, by the address it was asked for. A
  /// caller that spends the wrong record spends the wrong timeout, and that
  /// is the only place it shows.
  final Map<String, CatalogCapabilities> caps = {};

  /// What [probe] answers.
  CatalogCapabilities capabilities = CatalogCapabilities.stranger;

  /// How many times [probe] was called.
  int probes = 0;

  /// What [probe] throws instead of answering. A record no caller can read is
  /// main's "swallowed into stranger" case.
  Object? probeFailure;

  /// The answer [feeds] has no entry for. A case that asks for an address it
  /// never scripted is a bug in the case, so the default is a refusal.
  CatalogFeed? fallback;

  @override
  Future<CatalogFeed> fetch(
    Uri address, {
    CatalogCapabilities caps = CatalogCapabilities.stranger,
  }) {
    final url = address.toString();
    requested.add(url);
    this.caps[url] = caps;
    final held = pending[url];
    if (held != null) return held.future;
    final failure = failures[url];
    if (failure != null) return Future<CatalogFeed>.error(failure);
    final feed = feeds[url] ?? fallback;
    if (feed == null) {
      return Future<CatalogFeed>.error(CatalogGoneError(url));
    }
    return Future.value(feed);
  }

  @override
  Future<CatalogFeed> search(
    String terms, {
    required CatalogCapabilities caps,
  }) {
    final template = caps.searchTemplate;
    if (template == null) return Future<CatalogFeed>.error(StateError(terms));
    return fetch(
      Uri.parse(
        template.replaceAll('{searchTerms}', Uri.encodeComponent(terms)),
      ),
      caps: caps,
    );
  }

  @override
  Future<CatalogCapabilities> probe(Uri root) {
    probes++;
    final thrown = probeFailure;
    if (thrown != null) return Future<CatalogCapabilities>.error(thrown);
    return Future.value(capabilities);
  }
}

/// A lookup that answers [matches] for the entry at the same index, and null
/// for every other row. Records one call per lookup.
class FakeOwnedItemLookup {
  /// The ids the collection holds, by entry id.
  final Map<String, OwnedItemMatch> matches = {};

  /// One entry per call, holding the rows that call was asked about.
  final List<List<CatalogEntry>> calls = [];

  /// Set to fail the next lookup.
  Object? failure;

  /// The lookup itself, as [OwnedItemLookup].
  Future<List<OwnedItemMatch?>> call(List<CatalogEntry> entries) {
    calls.add(entries);
    final thrown = failure;
    if (thrown != null) {
      return Future<List<OwnedItemMatch?>>.error(thrown);
    }
    return Future.value([for (final entry in entries) matches[entry.id]]);
  }
}

/// A collection item with nothing on it but the seven answers carina reads.
class FakeOwnedItem implements CarinaItem {
  /// Builds one, with [kind] defaulting to the ebook kind the suites use.
  FakeOwnedItem({required this.id, required this.title, required this.kind});

  @override
  final String id;

  @override
  final String title;

  @override
  final ItemKind kind;

  @override
  String? get subtitle => null;

  @override
  CoverSource? get cover => null;

  @override
  DateTime get addedAt => DateTime.utc(2026);

  @override
  DateTime? get openedAt => null;
}
