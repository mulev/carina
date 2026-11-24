import 'package:flutter/widgets.dart';

import '../items/carina_item.dart';
import 'catalog_capabilities.dart';
import 'catalog_entry.dart';
import 'catalog_entry_detail.dart';
import 'catalog_feed.dart';
import 'catalog_fetch_error.dart';
import 'catalog_link.dart';
import 'catalog_source.dart';
import 'owned_items.dart';

/// What a host has to draw for one opened row: the item itself, the response
/// it was read out of, and the ending a failed detail request got.
typedef CatalogItemView = ({
  CatalogEntry entry,
  CatalogFeed feed,
  CatalogFetchError? error,
});

/// Opens an entry's page and runs the acquire that page starts.
///
/// A plain class with injected hooks rather than a mixin on a [State], which
/// is what lets a test assert the entitlement gate without mounting a surface.
/// It draws nothing and presents nothing: it answers *what* to show, and the
/// surface decides whether that is a pane or a sheet.
class CatalogAcquisitionController {
  /// Resolves pages through [source], and acquires through the injected hooks.
  CatalogAcquisitionController({
    required this.source,
    required this.capabilities,
    this.ownedItems,
    this.canAcquire,
    this.onAcquire,
    this.onOpenOwned,
  });

  /// Where an entry's detail responses are asked for.
  final CatalogSource source;

  /// Which rows the collection already holds. A row it holds never reaches an
  /// item page: it opens the copy the reader has.
  final OwnedItems? ownedItems;

  /// What the open source can be asked, right now.
  ///
  /// The same shape [CatalogLevels.capabilities] takes, for the same reason:
  /// the record is learned from the root response, after this controller is
  /// built. Required, because a detail request made with
  /// [CatalogCapabilities.stranger] still renders a page — with the wrong
  /// dialect's reading of it.
  final CatalogCapabilities Function() capabilities;

  /// Whether the reader may acquire at all — an entitlement gate the app
  /// supplies. Null allows every acquire, which is what an app with no gate
  /// gets.
  final Future<bool> Function(BuildContext context)? canAcquire;

  /// Runs the acquire. Null on a surface that only browses.
  final Future<void> Function(CatalogEntry entry, CatalogLink link)? onAcquire;

  /// Opens the copy the collection already holds.
  final Future<void> Function(CarinaItem item)? onOpenOwned;

  /// What a host should draw for [entry], or null when opening it was not a
  /// page at all — a row the collection already holds opens the copy in hand.
  ///
  /// A row whose files are already on it costs no request. A row that names
  /// detail addresses costs one per address, and a response that held nothing
  /// still opens the page from the row itself: the source has a page for this
  /// item and nothing on it carina can read, which is what the page then says.
  Future<CatalogItemView?> open(CatalogEntry entry) async {
    final owned = ownedItems?.matchOf(entry)?.item;
    if (owned != null) {
      await onOpenOwned?.call(owned);
      return null;
    }
    if (entry.acquisitionLinks.isNotEmpty) {
      return (entry: entry, feed: feedOf(entry), error: null);
    }
    try {
      final detail = await CatalogEntryDetail.fetch(
        entry,
        source: source,
        caps: capabilities(),
      );
      return detail == null
          ? (entry: entry, feed: feedOf(entry), error: null)
          : (entry: detail.entry, feed: detail.feed, error: null);
    } on Object catch (error) {
      // The item area is where this tap was opening the page, so the failure
      // fills it: the list the reader came from stays live behind it.
      return (
        entry: entry,
        feed: feedOf(entry),
        error: error is CatalogFetchError
            ? error
            : CatalogNetworkError(entry.id),
      );
    }
  }

  /// The response a page is given for a row whose files were already on it:
  /// one holding exactly this row, so what the source published *about this
  /// item* is what the page reads, and not a whole list's worth.
  static CatalogFeed feedOf(CatalogEntry entry) => CatalogFeed(
    id: entry.id,
    title: entry.title,
    entries: [entry],
    links: const [],
  );

  /// The one acquire path: the gate, then the app's own pipeline.
  ///
  /// Opening, scrolling and reading an item page are never gated — only this
  /// is. The duplicate question belongs to the pipeline the app injects, which
  /// is where the file being taken is known.
  Future<void> acquire(
    CatalogEntry entry,
    CatalogLink link,
    BuildContext context,
  ) async {
    final gate = canAcquire;
    if (gate != null && !await gate(context)) return;
    await onAcquire?.call(entry, link);
  }
}
