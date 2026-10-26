import 'package:flutter/foundation.dart';

import '../items/item_kind.dart';
import '../items/item_kind_registry.dart';
import 'catalog_capabilities.dart';
import 'catalog_entry.dart';

/// Which mechanism would answer one filter question.
enum CatalogFilterMechanism {
  /// A query the source documents, or an index it publishes.
  source,

  /// The rows on screen — what they declare about themselves.
  rows,

  /// Nothing can answer this question for this source; the pill is not drawn.
  none;

  /// True when the source itself would answer.
  bool get isSource => this == CatalogFilterMechanism.source;

  /// True when anything at all would answer.
  bool get narrows => this != CatalogFilterMechanism.none;
}

/// What each filter question can offer on one source.
@immutable
class CatalogFilterOffer {
  /// Holds one source's offer. Built by [CatalogFilterOffer.from]; the
  /// constructor is public so a test can state an offer outright.
  const CatalogFilterOffer({
    required this.languageCodes,
    required this.languageMechanism,
    required this.kinds,
    required this.kindMechanism,
    required this.kindsAreRecorded,
    required Map<String, String> kindQueryTokens,
    required Set<String> rowKinds,
  }) : _kindQueryTokens = kindQueryTokens,
       _rowKinds = rowKinds;

  /// Reads one source's record over the rows on screen.
  ///
  /// [CatalogCapabilities.stranger] carries the conservative answer to every
  /// question, so this needs no null branch: a stranger has no language
  /// mechanism and no recorded kinds, and offers exactly what the rows declare
  /// about themselves and nothing more.
  ///
  /// [kinds] is the app's registry: it decides which ids resolve to a kind at
  /// all, and the order they are offered in is its declaration order.
  factory CatalogFilterOffer.from({
    required CatalogCapabilities capabilities,
    required List<CatalogEntry> entries,
    required ItemKindRegistry kinds,
    required CatalogEntryKinds kindsOf,
  }) {
    final rowKinds = <String>{for (final entry in entries) ...kindsOf(entry)};
    final tokens = capabilities.kindQueryTokens;
    CatalogFilterMechanism mechanism(String id) =>
        _mechanismFor(id, kindQueryTokens: tokens, rowKinds: rowKinds);
    final offered = <String>{...capabilities.kinds, ...rowKinds};
    // Declaration order, which is the app's own: a kind the app never declared
    // has no name to draw and is not offered at all.
    final resolved = [
      for (final kind in kinds.kinds)
        if (offered.contains(kind.id) && mechanism(kind.id).narrows) kind,
    ];
    return CatalogFilterOffer(
      languageCodes: capabilities.languageCodes,
      // Reads the record's own getter over the query token and the index
      // address, so a source that publishes an index instead of a token draws
      // the pill too.
      languageMechanism: capabilities.hasLanguageMechanism
          ? CatalogFilterMechanism.source
          : CatalogFilterMechanism.none,
      kinds: resolved,
      // The picker header only distinguishes "the source answered" from "the
      // app answered", so rows and none collapse into one sentence here.
      kindMechanism: resolved.isEmpty
          ? CatalogFilterMechanism.none
          : resolved.any((kind) => mechanism(kind.id).isSource)
          ? CatalogFilterMechanism.source
          : mechanism(resolved.first.id),
      kindsAreRecorded: capabilities.kindsAreRecorded,
      kindQueryTokens: tokens,
      rowKinds: rowKinds,
    );
  }

  /// The language codes this source answers to, from its own record and
  /// nowhere else. Empty means no pill.
  final List<String> languageCodes;

  /// Which mechanism would answer the language question.
  final CatalogFilterMechanism languageMechanism;

  /// The kinds this source holds *and* something can answer for, in the app's
  /// declaration order.
  final List<ItemKind> kinds;

  /// The question-level mechanism, which is what the picker header reports.
  final CatalogFilterMechanism kindMechanism;

  /// True when [kinds] came from the capability record rather than being
  /// inferred from the rows on screen. An app footnote about what a source
  /// does not hold is drawn only where the record says it is complete.
  final bool kindsAreRecorded;

  final Map<String, String> _kindQueryTokens;
  final Set<String> _rowKinds;

  /// A pill is drawn only where its question has two or more answers a reader
  /// could choose between. One is not a filter: the picker's unfiltered row
  /// plus a single value is a control that can only be set to what the screen
  /// already shows, so the pill is noise.
  ///
  /// [languageCodes] is counted distinct because it is a plain list the
  /// record's decode path applies no de-duplication to; [kinds] is already
  /// resolved against a registry, so its length is exact.
  bool get drawsLanguagePill =>
      languageMechanism.narrows && languageCodes.toSet().length > 1;

  /// True when the kind question has two or more answers worth offering.
  bool get drawsKindPill => kindMechanism.narrows && kinds.length > 1;

  /// Which mechanism would answer this one kind, and
  /// [CatalogFilterMechanism.none] where nothing would.
  ///
  /// Per kind, not per source: a source may document a token for one kind and
  /// none for another, and then one is narrowed by the source and the other by
  /// the app on the very same source.
  CatalogFilterMechanism mechanismForKind(ItemKind kind) => _mechanismFor(
    kind.id,
    kindQueryTokens: _kindQueryTokens,
    rowKinds: _rowKinds,
  );

  /// A kind the source has a query token for is answered by the source; one
  /// the rows on screen already declare is answered by those rows. Nothing
  /// else can answer, so nothing else is offered.
  static CatalogFilterMechanism _mechanismFor(
    String id, {
    required Map<String, String> kindQueryTokens,
    required Set<String> rowKinds,
  }) {
    if (kindQueryTokens.containsKey(id)) return CatalogFilterMechanism.source;
    return rowKinds.contains(id)
        ? CatalogFilterMechanism.rows
        : CatalogFilterMechanism.none;
  }
}
