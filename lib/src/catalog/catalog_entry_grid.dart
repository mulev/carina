import 'package:flutter/material.dart';

import '../design_system/theme/spacing.dart';
import '../images/remote_image_cache.dart';
import '../layout/carina_breakpoints.dart';
import '../layout/tile_grid_delegate.dart';
import 'catalog_entry.dart';
import 'catalog_entry_tile.dart';

/// The level's entries as cover tiles, on the collection's own tile
/// arithmetic.
///
/// A [CustomScrollView] rather than a `GridView.builder` because the trailing
/// slot — the next page's spinner, the rows whose links leave the source — is
/// a full-width region and not a cell.
class CatalogEntryGrid extends StatelessWidget {
  /// Lays [entries] out as tiles.
  const CatalogEntryGrid({
    required this.entries,
    required this.onEntryTap,
    super.key,
    this.controller,
    this.onLoadMore,
    this.trailing,
    this.isOwned,
    this.ownedLabel,
    this.imageCache,
    this.breakpoints = const CarinaBreakpoints(),
  });

  /// The rows, in the source's own order.
  final List<CatalogEntry> entries;

  /// The surface's own controller — the one the phone list uses and the one a
  /// restored offset is jumped into. The grid creates none of its own, which
  /// is what makes a scroll survive a resize with no new mechanism.
  final ScrollController? controller;

  /// Opens one entry.
  final void Function(CatalogEntry entry) onEntryTap;

  /// Whether the collection already holds an entry's item.
  final CatalogEntryPredicate? isOwned;

  /// What an owned tile is marked with, in the app's words.
  final String? ownedLabel;

  /// Where a remote cover's bytes are read through.
  final RemoteImageCache? imageCache;

  /// Asks the source for its next page. Null on a level that has none, and on
  /// a screen that does not page at all.
  final VoidCallback? onLoadMore;

  /// What follows the last tile: nothing, the next page's spinner, or the rows
  /// that leave the source. Purely visual — the request is made by the last
  /// tile, not by this.
  final Widget? trailing;

  /// The thresholds the grid's geometry is read from.
  final CarinaBreakpoints breakpoints;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => CustomScrollView(
      controller: controller,
      // A scroll view handed a controller is not `primary`, so it needs this
      // to overscroll at all — which is what the pull-to-refresh above it
      // listens for on a level with one row of tiles.
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(top: CarinaSpacing.lg),
          sliver: SliverGrid.builder(
            gridDelegate: tileGridDelegate(
              constraints.maxWidth,
              tileExtent: (tileWidth) =>
                  CatalogEntryTile.extentFor(context, tileWidth),
              breakpoints: breakpoints,
            ),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              // Reaching the last tile is the request for the next page, and
              // the sliver grid only builds a tile when it scrolls into view.
              // The trailing sliver cannot carry this: a `SliverToBoxAdapter`
              // inflates its child during build, so the ask would fire on the
              // first frame and again on every append — the level's whole
              // paging chain walked on open.
              if (index == entries.length - 1 && onLoadMore != null) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onLoadMore!(),
                );
              }
              return CatalogEntryTile(
                entry: entry,
                isOwned: isOwned?.call(entry) ?? false,
                ownedLabel: ownedLabel,
                imageCache: imageCache,
                onTap: () => onEntryTap(entry),
              );
            },
          ),
        ),
        if (trailing != null) SliverToBoxAdapter(child: trailing),
      ],
    ),
  );
}
