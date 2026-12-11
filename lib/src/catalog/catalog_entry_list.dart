import 'package:flutter/material.dart';

import '../design_system/theme/spacing.dart';
import '../images/remote_image_cache.dart';
import '../layout/adaptive_layout.dart';
import '../layout/carina_breakpoints.dart';
import 'catalog_entry.dart';
import 'catalog_entry_grid.dart';

/// The entries of one level, in the shape this window calls for: a list of
/// rows in the single-column band, a grid of covers beside the rail above it.
///
/// Which entries those are, and whether this level has any, is the body's
/// question — this draws what it is given. The reader's place is the same
/// controller in both shapes, which is what makes a scroll survive a resize
/// with no new mechanism.
class CatalogEntryList extends StatelessWidget {
  /// Draws [rows] and [linksOut] in this window's shape.
  const CatalogEntryList({
    required this.rows,
    required this.linksOut,
    required this.padding,
    required this.onRefresh,
    required this.buildRow,
    required this.onEntryTap,
    super.key,
    this.isOwned,
    this.ownedLabel,
    this.imageCache,
    this.scrollController,
    this.onLoadMore,
    this.hasNextPage = false,
    this.isLoadingNextPage = false,
    this.breakpoints = const CarinaBreakpoints(),
  });

  /// The source's own rows, in the source's own order.
  final List<CatalogEntry> rows;

  /// The rows whose links leave this source's origin. They follow the rows in
  /// the list, and the grid's tiles in the wide window.
  final List<CatalogEntry> linksOut;

  /// What the list insets its rows by.
  final EdgeInsets padding;

  /// Re-asks for what is on screen.
  final Future<void> Function() onRefresh;

  /// One row as the widget the list draws. The body builds it, because a row
  /// needs the cover cache, the acquisition state and the launcher.
  final Widget Function(CatalogEntry entry, {required bool isLinkOut}) buildRow;

  /// Opens one entry from the grid, where tiles carry no row of their own.
  final void Function(CatalogEntry entry) onEntryTap;

  /// Whether the collection already holds an entry's item.
  final CatalogEntryPredicate? isOwned;

  /// What an owned tile is marked with, in the app's words.
  final String? ownedLabel;

  /// Where a remote cover's bytes are read through.
  final RemoteImageCache? imageCache;

  /// The surface's own scroll controller.
  final ScrollController? scrollController;

  /// Asks the source for the next page. Null on a screen that does not page.
  final VoidCallback? onLoadMore;

  /// Whether the level on screen advertises a next page.
  final bool hasNextPage;

  /// True while the next page is in flight.
  final bool isLoadingNextPage;

  /// The thresholds the band and the grid are read from.
  final CarinaBreakpoints breakpoints;

  bool get _asksForNextPage => hasNextPage && onLoadMore != null;

  /// The entries, under the pull-to-refresh every catalog screen offers.
  ///
  /// Both shapes take [AlwaysScrollableScrollPhysics] because both take a
  /// controller: a `ScrollView` handed one is not `primary`, and a non-primary
  /// list shorter than its viewport refuses the overscroll a
  /// [RefreshIndicator] needs — the gesture would simply do nothing on a level
  /// with four rows on it.
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: AdaptiveLayout.of(context, breakpoints: breakpoints).isSingleColumn
        ? _list()
        : _grid(),
  );

  Widget _grid() => CatalogEntryGrid(
    entries: rows,
    controller: scrollController,
    onEntryTap: onEntryTap,
    isOwned: isOwned,
    ownedLabel: ownedLabel,
    imageCache: imageCache,
    breakpoints: breakpoints,
    onLoadMore: _asksForNextPage ? onLoadMore : null,
    trailing: _gridTrailing(),
  );

  /// What follows the last tile: the rows that leave the source, and the
  /// spinner the next page will replace.
  Widget? _gridTrailing() {
    if (linksOut.isEmpty && !_asksForNextPage && !isLoadingNextPage) {
      return null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in linksOut) buildRow(entry, isLinkOut: true),
        if (_asksForNextPage || isLoadingNextPage) nextPageSpinner,
      ],
    );
  }

  /// The footer one page-in-flight draws, in both shapes.
  static const Widget nextPageSpinner = Padding(
    padding: EdgeInsets.all(CarinaSpacing.lg),
    child: Center(child: CircularProgressIndicator()),
  );

  Widget _list() => ListView.builder(
    controller: scrollController,
    physics: const AlwaysScrollableScrollPhysics(),
    padding: padding,
    itemCount: rows.length + linksOut.length + (isLoadingNextPage ? 1 : 0),
    itemBuilder: (context, index) {
      if (index < rows.length) {
        // Reaching the last row is the request for the next page: that row
        // only builds when it scrolls into view. The parent ignores a call it
        // cannot serve, so an extra one is free.
        if (index == rows.length - 1 && _asksForNextPage) {
          WidgetsBinding.instance.addPostFrameCallback((_) => onLoadMore!());
        }
        return buildRow(rows[index], isLinkOut: false);
      }
      final outIndex = index - rows.length;
      if (outIndex < linksOut.length) {
        return buildRow(linksOut[outIndex], isLinkOut: true);
      }
      return nextPageSpinner;
    },
  );
}
