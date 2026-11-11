import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../design_system/components/empty_state.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../images/remote_image_cache.dart';
import '../items/item_kind.dart';
import '../l10n/carina_l10n_context.dart';
import '../layout/carina_breakpoints.dart';
import '../services/external_link_launcher.dart';
import 'catalog_entry.dart';
import 'catalog_entry_grouping.dart';
import 'catalog_entry_list.dart';
import 'catalog_entry_row.dart';
import 'catalog_failure_region.dart';
import 'catalog_feed.dart';
import 'catalog_fetch_error.dart';
import 'catalog_grouped_entry_list.dart';
import 'catalog_link.dart';
import 'catalog_search_controller.dart';
import 'catalog_search_examples.dart';
import 'catalog_status_line.dart';
import 'owned_items.dart';

/// How one surface's acquisitions are read and acted on by the rows that draw
/// them.
///
/// One value rather than six parameters threaded through three widgets: a
/// surface that wires Phase 19's download manager in answers all of it from
/// the same object, and a surface that acquires nothing passes null.
@immutable
class CatalogRowAcquisition {
  /// Reads status through [statusOf] and acts through the callbacks.
  const CatalogRowAcquisition({
    required this.statusOf,
    this.onRetry,
    this.onDismiss,
    this.onCancel,
    this.retryTooltip,
    this.cancelLabel,
  });

  /// This row's transfer, right now.
  final CatalogAcquisitionStatusOf statusOf;

  /// Retries a failed transfer.
  final void Function(CatalogEntry entry)? onRetry;

  /// Dismisses a failed transfer.
  final void Function(CatalogEntry entry)? onDismiss;

  /// Cancels a running transfer.
  final void Function(CatalogEntry entry)? onCancel;

  /// Tooltip on the retry affordance, in the app's words.
  final String? retryTooltip;

  /// Announced for the cancel affordance, in the app's words.
  final String? cancelLabel;
}

/// The loading, error, empty, list and pagination states of one level.
class CatalogBody extends StatefulWidget {
  /// Draws the level [feed] answered.
  const CatalogBody({
    required this.feed,
    required this.isLoading,
    required this.error,
    required this.searchController,
    required this.onRefresh,
    required this.onRetry,
    required this.onClearSearch,
    required this.onOpenItem,
    required this.onOpenLevel,
    required this.sourceUrl,
    required this.sourceName,
    required this.levelTitle,
    super.key,
    this.visibleEntries,
    this.ownedItems,
    this.ownedLabel,
    this.capMarkOf,
    this.capListenable,
    this.acquisition,
    this.kindOf,
    this.opensItem = entryOffersAcquisition,
    this.imageCache,
    this.onWayOut,
    this.onExampleTap,
    this.onLoadMore,
    this.isLoadingNextPage = false,
    this.scrollController,
    this.failureWhat,
    this.onBackToFrontPage,
    this.statusLineSpec,
    this.canGroup = false,
    this.breakpoints = const CarinaBreakpoints(),
    this.externalLaunch = launchUrl,
  });

  /// What this level answered, or null while the first load is in flight.
  final CatalogFeed? feed;

  /// The rows to draw, where the app narrowed the source's own list itself.
  /// Null draws [CatalogFeed.entries].
  final List<CatalogEntry>? visibleEntries;

  /// True while this level is being asked for.
  final bool isLoading;

  /// Why the level could not be read, or null.
  final CatalogFetchError? error;

  /// This session's search field state.
  final CatalogSearchController searchController;

  /// Which rows the collection already holds, or null on a surface that
  /// answers the question for nobody — the body only reads it.
  final OwnedItems? ownedItems;

  /// What an owned row is marked with, in the app's words.
  final String? ownedLabel;

  /// What a row the app's own cap refuses is marked with, in the app's words.
  /// Null is an app with no cap, which marks nothing.
  final CatalogCapMarkOf? capMarkOf;

  /// The cap itself, as something to listen to: the rows re-read it whenever
  /// it fires.
  final Listenable? capListenable;

  /// How this surface's acquisitions are read and acted on.
  final CatalogRowAcquisition? acquisition;

  /// What the app says a row is. Null draws no kind chip.
  final ItemKind? Function(CatalogEntry entry)? kindOf;

  /// Whether a row opens an item page rather than a level.
  final CatalogEntryPredicate opensItem;

  /// Where a remote cover's bytes are read through.
  final RemoteImageCache? imageCache;

  /// Re-asks for what is on screen.
  final Future<void> Function() onRefresh;

  /// Repeats the request that failed.
  final VoidCallback onRetry;

  /// Leaves the search this level answers.
  final VoidCallback onClearSearch;

  /// Opens one row's item page.
  final void Function(CatalogEntry entry) onOpenItem;

  /// Walks into the level one row points at.
  final void Function(CatalogEntry entry) onOpenLevel;

  /// Opens the way out a subject chip carries.
  final void Function(CatalogLink link)? onWayOut;

  /// Runs one of the source's published example queries. Null on a host that
  /// cannot start a search, where the examples are not drawn at all.
  final ValueChanged<String>? onExampleTap;

  /// Called when the reader reaches the end of the source's own list. Null on
  /// a screen that does not page.
  final VoidCallback? onLoadMore;

  /// True while the next page is in flight.
  final bool isLoadingNextPage;

  /// The surface's own scroll controller.
  final ScrollController? scrollController;

  /// What the failed request was opening, for the failure sentence. Null where
  /// the source's front page is what failed.
  final String? failureWhat;

  /// Returns to the source's front page. Null where the front page is what
  /// failed, or is already on screen around this body.
  final VoidCallback? onBackToFrontPage;

  /// The address this level was fetched from. Its origin decides which
  /// navigation rows are levels and which are links out.
  final String sourceUrl;

  /// The source's own name, as it was saved.
  final String sourceName;

  /// The level's own name, in the source's words.
  final String levelTitle;

  /// The line above this list, or null on a region whose line belongs to the
  /// screen around it.
  final CatalogStatusLineSpec? statusLineSpec;

  /// Whether this screen may group a flat list itself.
  final bool canGroup;

  /// The thresholds the band and the grid are read from.
  final CarinaBreakpoints breakpoints;

  /// Overrides the platform launcher in tests.
  final ExternalUrlLaunch externalLaunch;

  @override
  State<CatalogBody> createState() => _CatalogBodyState();
}

class _CatalogBodyState extends State<CatalogBody> {
  /// What the reader chose to group by, kept only while this list is on
  /// screen. Null until they choose, which is the first offered axis.
  CatalogGroupAxis? _axis;

  List<CatalogEntry> get _entries =>
      widget.visibleEntries ?? widget.feed?.entries ?? const [];

  @override
  Widget build(BuildContext context) {
    final partition = _partitioned();
    final grouped = _groupedView(partition.rows);
    final line = grouped == null
        ? widget.statusLineSpec
        : CatalogStatusLineSpec.grouped(
            count: partition.rows.length,
            axis: catalogGroupAxisLabel(context.carinaL10n, grouped.axis),
          );
    final content = _content(context, partition, grouped);
    if (line == null) return content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            CarinaSpacing.lg,
            0,
            CarinaSpacing.lg,
            CarinaSpacing.sm,
          ),
          child: CatalogStatusLine(spec: line),
        ),
        Expanded(child: content),
      ],
    );
  }

  /// The groups to draw, or null where the list is the source's own shape or
  /// this screen may not group at all.
  CatalogGroupedView? _groupedView(List<CatalogEntry> entries) {
    if (!widget.canGroup || widget.isLoading || widget.error != null) {
      return null;
    }
    return CatalogEntryGrouping.viewFor(
      widget.feed,
      entries,
      hasActiveSearch: widget.searchController.hasActiveSearch,
      chosenAxis: _axis,
      holdsItem: widget.opensItem,
    );
  }

  Widget _content(
    BuildContext context,
    ({List<CatalogEntry> rows, List<CatalogEntry> linksOut}) partition,
    CatalogGroupedView? grouped,
  ) {
    final l10n = context.carinaL10n;
    if (widget.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = widget.error;
    // A level that will not open is that level's failure. Where nothing was on
    // screen behind it, it is the whole screen; where something was, the list
    // stays mounted under it (see the end of this method).
    if (error != null && widget.feed == null) return _failure(context, error);

    final search = widget.searchController;
    final onExampleTap = widget.onExampleTap;
    if (search.showsSearchExamples && onExampleTap != null) {
      return CatalogSearchExamples(
        examples: search.service?.examples ?? const [],
        onExampleTap: onExampleTap,
      );
    }

    final rows = partition.rows;
    final linksOut = partition.linksOut;
    final feed = widget.feed;
    // One sentence covers both shapes a source answers a fruitless search
    // with: an empty response, and the one row whose only way forward is the
    // source's own front page.
    if (search.hasActiveSearch &&
        (rows.isEmpty || (feed != null && feed.saysNothingFound))) {
      return CarinaEmptyState(
        title: l10n.catalogSearchNothingFound(
          widget.sourceName,
          search.currentSearchQuery!,
        ),
        actionLabel: l10n.catalogClearSearch,
        onAction: widget.onClearSearch,
      );
    }
    if (rows.isEmpty && linksOut.isEmpty) {
      return Center(child: Text(l10n.catalogLevelEmpty(widget.levelTitle)));
    }

    final padding = EdgeInsets.fromLTRB(
      CarinaSpacing.sm,
      CarinaSpacing.sm,
      CarinaSpacing.sm,
      CarinaSpacing.sm + MediaQuery.paddingOf(context).bottom,
    );
    final list = grouped != null
        ? RefreshIndicator(
            onRefresh: widget.onRefresh,
            child: CatalogGroupedEntryList(
              groups: grouped.groups,
              axis: grouped.axis,
              offeredAxes: grouped.offered,
              onAxisSelected: (next) => setState(() => _axis = next),
              buildRow: (entry) => _row(entry, isLinkOut: false),
              padding: padding,
              scrollController: widget.scrollController,
              onLoadMore: widget.feed?.hasNext ?? false
                  ? widget.onLoadMore
                  : null,
              isLoadingNextPage: widget.isLoadingNextPage,
            ),
          )
        : CatalogEntryList(
            rows: rows,
            linksOut: linksOut,
            padding: padding,
            onRefresh: widget.onRefresh,
            buildRow: _row,
            onEntryTap: _openFromGrid,
            isOwned: (entry) => widget.ownedItems?.contains(entry) ?? false,
            ownedLabel: widget.ownedLabel,
            imageCache: widget.imageCache,
            scrollController: widget.scrollController,
            onLoadMore: widget.onLoadMore,
            hasNextPage: widget.feed?.hasNext ?? false,
            isLoadingNextPage: widget.isLoadingNextPage,
            breakpoints: widget.breakpoints,
          );
    if (error == null) return list;
    return Stack(
      children: [
        list,
        Positioned.fill(child: _failure(context, error)),
      ],
    );
  }

  /// What a level that would not load looks like, over whatever was already on
  /// screen. Opaque on purpose: the rows behind it are the reader's place, not
  /// a backdrop to read the failure through.
  Widget _failure(BuildContext context, CatalogFetchError error) => ColoredBox(
    color: context.carinaColors.background,
    child: CatalogFailureRegion(
      error: error,
      sourceName: widget.sourceName,
      what: widget.failureWhat,
      onRetry: widget.onRetry,
      onBackToFrontPage: widget.onBackToFrontPage,
    ),
  );

  /// A tile carries no row of its own, so the grid routes a tap by the one
  /// answer the list rows route by.
  void _openFromGrid(CatalogEntry entry) => widget.opensItem(entry)
      ? widget.onOpenItem(entry)
      : widget.onOpenLevel(entry);

  Widget _row(CatalogEntry entry, {required bool isLinkOut}) {
    final acquisition = widget.acquisition;
    return CatalogEntryRow(
      entry: entry,
      isLinkOut: isLinkOut,
      isOwned: widget.ownedItems?.contains(entry) ?? false,
      ownedLabel: widget.ownedLabel,
      capMarkOf: widget.capMarkOf,
      capListenable: widget.capListenable,
      kind: widget.kindOf?.call(entry),
      status: acquisition?.statusOf(entry) ?? const CatalogAcquisitionStatus(),
      onRetry: acquisition?.onRetry == null
          ? null
          : () => acquisition!.onRetry!(entry),
      onDismiss: acquisition?.onDismiss == null
          ? null
          : () => acquisition!.onDismiss!(entry),
      onCancel: acquisition?.onCancel == null
          ? null
          : () => acquisition!.onCancel!(entry),
      retryTooltip: acquisition?.retryTooltip,
      cancelLabel: acquisition?.cancelLabel,
      imageCache: widget.imageCache,
      opensItem: widget.opensItem,
      onWayOut: widget.onWayOut,
      onOpenItem: widget.onOpenItem,
      onOpenLevel: widget.onOpenLevel,
      externalLaunch: widget.externalLaunch,
    );
  }

  ({List<CatalogEntry> rows, List<CatalogEntry> linksOut}) _partitioned() {
    final entries = _entries;
    if (widget.searchController.hasActiveSearch) {
      // A source's match rows are results too: a search answered in three
      // parts — matching authors, matching subjects, then items — loses the
      // first two to a filter that keeps only acquirable rows. Nothing is
      // merged and nothing is reordered.
      return (rows: entries, linksOut: const []);
    }

    final rows = <CatalogEntry>[];
    final linksOut = <CatalogEntry>[];
    for (final entry in entries) {
      if (entry.isNavigationEntry && !entry.opensInSource(widget.sourceUrl)) {
        linksOut.add(entry);
      } else {
        rows.add(entry);
      }
    }
    return (rows: rows, linksOut: linksOut);
  }
}
