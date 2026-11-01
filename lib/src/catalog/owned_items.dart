import 'package:flutter/foundation.dart';

import '../items/carina_item.dart';
import 'catalog_entry.dart';

/// The collection's copy of one row, with how sure the match is.
///
/// The app builds these: how a remote row is matched against a collection —
/// by identifier, by title and author, by hash — is the app's question, so
/// only the app can say which copy answered and how well.
final class OwnedItemMatch {
  /// Both answers are the app's, and neither has a sensible default, so both
  /// stay required.
  const OwnedItemMatch({required this.item, required this.score});

  /// The collection's own copy of the row.
  final CarinaItem item;

  /// How sure the app is that [item] is the row, on the app's own scale.
  final double score;
}

/// Answers which of [entries] the collection already holds, one answer per row
/// in the same order, null where it holds none.
///
/// One call per load, never one per row: how the app matches a remote row
/// against its own collection — by identifier, by title and author, by hash —
/// is the app's question, and carina only asks it once per list.
typedef OwnedItemLookup =
    Future<List<OwnedItemMatch?>> Function(List<CatalogEntry> entries);

/// Which rows of the list on screen the collection already holds.
///
/// One lookup per load, never one per row. An appended page calls [refreshFor]
/// again with the merged list, so a 50-row list arriving as two pages costs
/// two lookups. Only a level change calls [clear]. A collection change while
/// the list is up re-runs that same one lookup, so an item added elsewhere
/// marks its row without a reload.
class OwnedItems extends ChangeNotifier {
  /// Answers through [_lookup], which is the one collaborator and is always
  /// injected.
  ///
  /// [holdsItem] keeps folders out of the lookup — a row is a folder or an
  /// item, exactly as the row itself decides what a tap does.
  /// [collectionChanges] is anything that fires when the app's collection
  /// changed; null where the app has nothing to report.
  OwnedItems(
    this._lookup, {
    this.holdsItem = entryOffersAcquisition,
    Listenable? collectionChanges,
  }) : _collectionChanges = collectionChanges {
    collectionChanges?.addListener(_reload);
  }

  final OwnedItemLookup _lookup;
  final Listenable? _collectionChanges;

  /// Which rows are worth asking about.
  final CatalogEntryPredicate holdsItem;

  final Map<String, OwnedItemMatch> _owned = {};
  List<CatalogEntry> _entries = const [];

  /// The lookup outlives the surface that asked for it: a source dismissed
  /// mid-lookup disposes this while the answer is still in flight, and
  /// notifying after that is an error, not a no-op.
  bool _disposed = false;

  /// The collection's copy of [entry] with the score that matched it, or null
  /// when the collection does not hold it.
  OwnedItemMatch? matchOf(CatalogEntry entry) => _owned[entry.id];

  /// Whether the collection already holds [entry]. Chrome takes this as a
  /// tear-off.
  bool contains(CatalogEntry entry) => _owned.containsKey(entry.id);

  /// Replaces the answer set with one lookup over [entries].
  ///
  /// After a page appends, call it with the **whole** list, page one included:
  /// the answer map is swapped only once the lookup returns, so rows already
  /// marked keep their mark while the merged lookup is in flight.
  Future<void> refreshFor(List<CatalogEntry> entries) async {
    _entries = entries;
    final asked = [
      for (final entry in entries)
        if (holdsItem(entry)) entry,
    ];
    if (asked.isEmpty) return;
    final List<OwnedItemMatch?> matches;
    try {
      matches = await _lookup(asked);
    } on Object catch (_) {
      // A collection that cannot be read marks nothing; it never blocks the
      // list, and the rows stand exactly as the source sent them.
      return;
    }
    if (_disposed) return;
    _owned.clear();
    for (var i = 0; i < asked.length && i < matches.length; i++) {
      final match = matches[i];
      if (match != null) _owned[asked[i].id] = match;
    }
    notifyListeners();
  }

  /// Drops every answer — the list on screen is being replaced.
  void clear() {
    _entries = const [];
    if (_owned.isEmpty) return;
    _owned.clear();
    notifyListeners();
  }

  void _reload() {
    if (_entries.isEmpty) return;
    refreshFor(_entries);
  }

  @override
  void dispose() {
    _disposed = true;
    _collectionChanges?.removeListener(_reload);
    super.dispose();
  }
}
