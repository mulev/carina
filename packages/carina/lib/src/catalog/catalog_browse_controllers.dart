import 'package:flutter/foundation.dart';

import 'catalog_capabilities.dart';
import 'catalog_entry.dart';
import 'catalog_kind_filter_controller.dart';
import 'catalog_language_filter_controller.dart';
import 'catalog_search_controller.dart';
import 'owned_items.dart';

/// The controllers one browsing session runs on, and the record of which of
/// them it created.
///
/// Who created a controller decides who disposes it: a host that hands one in
/// — a test with a spy, a surface that shares one across mounts — keeps it
/// afterwards, and only the ones built here are cleaned up by [dispose].
class CatalogBrowseControllers {
  /// Builds the set, creating only what it was not given.
  ///
  /// Both filter questions open unanswered on every source: the device's
  /// locale is not an answer the reader gave, and an unanswered pair composes
  /// no token at all into the first address.
  CatalogBrowseControllers({
    required OwnedItemLookup ownedItemLookup,
    CatalogSearchController? search,
    CatalogLanguageFilterController? language,
    CatalogKindFilterController? kind,
    CatalogEntryPredicate holdsItem = entryOffersAcquisition,
    Listenable? collectionChanges,
  }) : search = search ?? CatalogSearchController(),
       language = language ?? CatalogLanguageFilterController(),
       kind = kind ?? CatalogKindFilterController(),
       // Always this session's own: the marks follow the list on screen, and a
       // shared set would answer another source's rows.
       ownedItems = OwnedItems(
         ownedItemLookup,
         holdsItem: holdsItem,
         collectionChanges: collectionChanges,
       ) {
    _created = [
      if (search == null) this.search,
      if (language == null) this.language,
      if (kind == null) this.kind,
      ownedItems,
    ];
  }

  /// This session's search field state.
  final CatalogSearchController search;

  /// This session's language answer.
  final CatalogLanguageFilterController language;

  /// This session's kind answer.
  final CatalogKindFilterController kind;

  /// Which rows of the list on screen the collection already holds.
  final OwnedItems ownedItems;

  late final List<ChangeNotifier> _created;

  List<ChangeNotifier> get _all => [search, language, kind, ownedItems];

  /// Gives [search] the service [capabilities] documents, or none where the
  /// source documents no search at all.
  ///
  /// The record is read once per open by the front-page controller, so this
  /// costs no request of its own and is safe to call on every rebuild.
  void resolveSearchService(CatalogCapabilities capabilities) {
    search.service = CatalogSearchService.of(capabilities);
  }

  /// Calls [listener] whenever any of them changes: one surface, one rebuild.
  void addListener(VoidCallback listener) {
    for (final notifier in _all) {
      notifier.addListener(listener);
    }
  }

  /// Stops calling [listener].
  void removeListener(VoidCallback listener) {
    for (final notifier in _all) {
      notifier.removeListener(listener);
    }
  }

  /// Disposes exactly the controllers this set created.
  void dispose() {
    for (final notifier in _created) {
      notifier.dispose();
    }
  }
}
