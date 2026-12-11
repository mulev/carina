import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'catalog_entry.dart';
import 'catalog_feed.dart';
import 'catalog_link.dart';

/// What one source can be asked, as a storable document.
///
/// Absent, unreadable, or written against a [schema] this reader does not
/// know all read back as [stranger], so a source the app knows nothing about
/// still opens and still browses — with the careful answer to every question.
///
/// Kinds are the app's, held as the ids of its own declared kinds. Carina
/// never resolves one into a format: the document is a record of what a source
/// has been seen to answer, and what those answers mean is the app's.
@immutable
class CatalogCapabilities {
  /// Records what one source can be asked. Every field defaults to the
  /// careful answer, which is what makes [stranger] a bare constructor call.
  const CatalogCapabilities({
    this.sourceDialect,
    this.languageQueryToken,
    this.languageIndexUrl,
    this.languageCodes = const [],
    this.kinds = const {},
    this.kindQueryTokens = const {},
    this.kindsAreRecorded = false,
    this.primaryWayIn,
    this.searchTemplate,
    this.searchExamples = const [],
    this.authKind,
    this.requestTimeout = const Duration(seconds: 12),
  });

  /// The version this reader writes. Bumped whenever a field's meaning
  /// changes.
  ///
  /// The numbering is the donor's, continued rather than restarted: a shipped
  /// fablum wrote version 2 of this same document, so carina's own first shape
  /// is 3 and a future bump can never collide with a meaning already in the
  /// field.
  static const int schema = 3;

  /// The versions [fromStoredJson] reads. 3 and 1 are this class's own
  /// shapes; 2 is the donor's, which differs only in the two key names read
  /// below. A document carrying any other value is read as [stranger] and
  /// re-derived on the next root fetch.
  static const Set<int> _readableSchemas = {1, 2, 3};

  /// Which dialect reads this source's responses, as the dialect named itself.
  ///
  /// Opaque: carina stores it, hands it back, and never interprets it. The
  /// dialect chooses its own spelling and is the only thing that reads it.
  final String? sourceDialect;

  /// The query token this source documents for a language, with the code
  /// appended. Null where the source documents no such token.
  final String? languageQueryToken;

  /// The address of a language index this source publishes, or null.
  final String? languageIndexUrl;

  /// The language codes this source has been seen to answer for, first seen
  /// first. Empty means no answer is known — which is not the same as no
  /// mechanism. Only ever widened.
  final List<String> languageCodes;

  /// The ids of the kinds this source has been seen to hold. Only ever
  /// widened.
  final Set<String> kinds;

  /// The query token this source answers for each kind id it narrows itself.
  /// A kind absent here is narrowed by the app over the rows on screen.
  final Map<String, String> kindQueryTokens;

  /// Whether [kinds] is this source's whole list rather than what has been
  /// seen so far. False on a stranger, where an absent kind means "not yet
  /// seen" and nothing may be said about what the source does not publish.
  final bool kindsAreRecorded;

  /// The absolute address of the way in that supplies the items on the front
  /// page. Null means "use the first way in".
  final String? primaryWayIn;

  /// This source's search address with `{searchTerms}` left in it, already
  /// reconciled with the source's own origin. Null where the source publishes
  /// no search service, and then no field is drawn.
  final String? searchTemplate;

  /// The example queries this source's own description suggests, in its own
  /// words. Never translated.
  final List<String> searchExamples;

  /// The sign-in scheme this source answered a 401 with, or null.
  final String? authKind;

  /// How long to wait for this source's replies.
  final Duration requestTimeout;

  /// Every question answered the careful way, for a source nothing is known
  /// about: no dialect recorded, no language mechanism and no known codes,
  /// kinds inferred from the rows on screen, no search service, the default
  /// timeout, and the first way in for the items.
  static const CatalogCapabilities stranger = CatalogCapabilities();

  /// Whether anything at all can answer a language question for this source.
  bool get hasLanguageMechanism =>
      languageQueryToken != null || languageIndexUrl != null;

  /// Whether a language token may be appended to this source's addresses.
  bool get answersLanguage => languageQueryToken != null;

  /// Whether this source narrows by kind itself, rather than the app doing it
  /// over the rows on screen.
  bool get answersKind => kindQueryTokens.isNotEmpty;

  /// Whether this record offers [entry] to a reader, with [kindsOf] answering
  /// what the row declares itself to be.
  ///
  /// True for every row on a source whose kinds were never recorded: an absent
  /// kind means "not yet seen" there ([kindsAreRecorded]), and nothing may be
  /// dropped on the strength of a guess.
  ///
  /// True for a row that declares nothing at all. On a source whose files live
  /// on pages of their own that is every row, and a way in carries none
  /// either.
  ///
  /// False only where the row says what it is and the record offers none of
  /// it. A mixed row stays: one of its kinds is on offer.
  bool offersEntry(CatalogEntry entry, {required CatalogEntryKinds kindsOf}) {
    if (!kindsAreRecorded) return true;
    final declared = kindsOf(entry);
    if (declared.isEmpty) return true;
    return declared.any(kinds.contains);
  }

  /// The document as a map.
  ///
  /// Both collections are written sorted and [languageCodes] keeps its own
  /// order, so two equal records always encode to the same bytes — which is
  /// what a "did anything change" comparison rests on.
  Map<String, dynamic> toJson() => {
    'schema': schema,
    'sourceDialect': sourceDialect,
    'languageQueryToken': languageQueryToken,
    'languageIndexUrl': languageIndexUrl,
    'languageCodes': languageCodes,
    'kinds': _sorted(kinds),
    'kindQueryTokens': {
      for (final kind in _sorted(kindQueryTokens.keys))
        kind: kindQueryTokens[kind],
    },
    'kindsAreRecorded': kindsAreRecorded,
    'primaryWayIn': primaryWayIn,
    'searchTemplate': searchTemplate,
    'searchExamples': searchExamples,
    'authKind': authKind,
    'timeoutMs': requestTimeout.inMilliseconds,
  };

  static List<String> _sorted(Iterable<String> values) =>
      values.toList(growable: false)..sort();

  /// The document as it goes into storage.
  String encode() => jsonEncode(toJson());

  /// Reads one stored document, whichever version wrote it.
  ///
  /// Returns [stranger] for null, for empty, for anything that is not a JSON
  /// object, for a [schema] this reader does not know, and for a document
  /// whose fields carry the wrong types. Never throws.
  static CatalogCapabilities fromStoredJson(String? source) {
    if (source == null || source.isEmpty) return stranger;
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic>) return stranger;
      if (!_readableSchemas.contains(decoded['schema'])) return stranger;
      // Version 1 is two documents: this class's own first shape, and the one
      // the donor wrote before renumbering to 2 — which it did *because* its
      // kinds stopped meaning what they say. Reading that one back would
      // import the stale meaning, so it keeps the donor's answer: a stranger,
      // re-derived on the next root fetch. `dialect` is the tell, because no
      // document of this class's own ever carries that key.
      if (decoded['schema'] == 1 && decoded['dialect'] != null) return stranger;
      final tokens = decoded['kindQueryTokens'];
      return CatalogCapabilities(
        // Version 2 — the donor's — spells these two `dialect` and
        // `booksWayIn`. Every other key it writes is already this one's.
        sourceDialect:
            (decoded['sourceDialect'] ?? decoded['dialect']) as String?,
        languageQueryToken: decoded['languageQueryToken'] as String?,
        languageIndexUrl: decoded['languageIndexUrl'] as String?,
        languageCodes: _strings(decoded['languageCodes']),
        kinds: _strings(decoded['kinds']).toSet(),
        kindQueryTokens: {
          if (tokens is Map)
            for (final entry in tokens.entries)
              if (entry.key is String && entry.value is String)
                entry.key as String: entry.value as String,
        },
        kindsAreRecorded: decoded['kindsAreRecorded'] as bool? ?? false,
        primaryWayIn:
            (decoded['primaryWayIn'] ?? decoded['booksWayIn']) as String?,
        searchTemplate: decoded['searchTemplate'] as String?,
        searchExamples: _strings(decoded['searchExamples']),
        authKind: decoded['authKind'] as String?,
        requestTimeout: Duration(
          milliseconds: decoded['timeoutMs'] as int? ?? 12000,
        ),
      );
    } on Object catch (_) {
      return stranger;
    }
  }

  static List<String> _strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  /// This record with the named answers replaced.
  ///
  /// Every parameter is nullable and absent means "keep", so a field is never
  /// cleared through here. Clearing one is re-deriving the record, which is
  /// [refreshedFrom]'s job.
  CatalogCapabilities copyWith({
    String? sourceDialect,
    String? languageQueryToken,
    String? languageIndexUrl,
    List<String>? languageCodes,
    Set<String>? kinds,
    Map<String, String>? kindQueryTokens,
    bool? kindsAreRecorded,
    String? primaryWayIn,
    String? searchTemplate,
    List<String>? searchExamples,
    String? authKind,
    Duration? requestTimeout,
  }) => CatalogCapabilities(
    sourceDialect: sourceDialect ?? this.sourceDialect,
    languageQueryToken: languageQueryToken ?? this.languageQueryToken,
    languageIndexUrl: languageIndexUrl ?? this.languageIndexUrl,
    languageCodes: languageCodes ?? this.languageCodes,
    kinds: kinds ?? this.kinds,
    kindQueryTokens: kindQueryTokens ?? this.kindQueryTokens,
    kindsAreRecorded: kindsAreRecorded ?? this.kindsAreRecorded,
    primaryWayIn: primaryWayIn ?? this.primaryWayIn,
    searchTemplate: searchTemplate ?? this.searchTemplate,
    searchExamples: searchExamples ?? this.searchExamples,
    authKind: authKind ?? this.authKind,
    requestTimeout: requestTimeout ?? this.requestTimeout,
  );

  /// This record as [feed] — one successful root response, read by
  /// [parsedWith] — shows the source today.
  ///
  /// Four answers are re-derived; the rest are carried over, because no single
  /// response can tell us about a sign-in, a documented query token, a search
  /// service or a timeout. Kinds and language codes only widen: one response
  /// that happens to hold none of a kind is not evidence that the source has
  /// none, and [kindsAreRecorded] is never re-derived for the same reason.
  ///
  /// Every derivation reads the rows this record offers ([offersEntry]), never
  /// the rows the response carried: a row the record declines to list would
  /// otherwise learn its own kind, and its own language, straight back into
  /// the record on the next fetch.
  CatalogCapabilities refreshedFrom(
    CatalogFeed feed, {
    required CatalogEntryKinds kindsOf,
    String? parsedWith,
  }) {
    final offered = feed.entries
        .where((entry) => offersEntry(entry, kindsOf: kindsOf))
        .toList(growable: false);
    return copyWith(
      sourceDialect: parsedWith ?? sourceDialect,
      languageCodes: {
        ...languageCodes,
        for (final entry in offered)
          if (entry.language != null) entry.language!,
      }.toList(),
      kinds: {...kinds, for (final entry in offered) ...kindsOf(entry)},
      primaryWayIn: primaryWayIn ?? _acquisitionWayIn(offered),
    );
  }

  /// The first way in whose own link says it answers with items —
  /// `kind=acquisition` in the source's own media type. This is the only
  /// derivation step that costs no request; fetching a way in to see whether
  /// it holds items belongs to add time.
  ///
  /// Never a title match: a title is the source's words, not a protocol, and a
  /// source in another language has none of ours.
  static String? _acquisitionWayIn(Iterable<CatalogEntry> entries) {
    for (final entry in entries) {
      for (final link in entry.links) {
        if (link.rel == CatalogLinkRel.subsection &&
            (link.type?.contains('kind=acquisition') ?? false)) {
          return link.href;
        }
      }
    }
    return null;
  }
}
