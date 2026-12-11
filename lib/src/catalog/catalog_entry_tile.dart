import 'package:flutter/material.dart';

import '../collection/cards/carina_item_tile.dart';
import '../collection/cards/generated_cover_art.dart';
import '../design_system/components/chip.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../images/remote_image.dart';
import '../images/remote_image_cache.dart';
import '../layout/carina_breakpoints.dart';
import '../layout/tile_grid_delegate.dart';
import 'catalog_entry.dart';

/// One entry as a cover tile: the art on top, then the source's own title and
/// author.
///
/// The same data the row carries, in a different arrangement. It draws its own
/// cover rather than reusing the row's slot — that one is a fixed 60 by 80 —
/// and reserves [CarinaItemTile.stripHeight] under it, because that is the
/// height the grid sized its cell from.
///
/// The cover is the entry's own first image link, so a tile costs no request
/// of its own to learn an address; where the source published none, it draws
/// generated art at the tile's own size.
class CatalogEntryTile extends StatelessWidget {
  /// Draws [entry] as a tile.
  const CatalogEntryTile({
    required this.entry,
    super.key,
    this.onTap,
    this.isOwned = false,
    this.ownedLabel,
    this.imageCache,
  });

  /// The row the source published.
  final CatalogEntry entry;

  /// Opens this entry. Null leaves the tile inert.
  final VoidCallback? onTap;

  /// Whether the collection already holds this entry's item.
  final bool isOwned;

  /// What an owned tile is marked with, in the app's words.
  final String? ownedLabel;

  /// Where a remote cover's bytes are read through. Null draws generated art
  /// instead of fetching.
  final RemoteImageCache? imageCache;

  /// The main-axis extent one tile needs at [tileWidth]: the cover and the
  /// strip the collection's own tile reserves.
  ///
  /// [CarinaItemTile.stripHeight] already reserves a chip line with a gap
  /// above it, and this tile's mark sits in exactly that slot — so the strip
  /// is the whole answer. Adding a mark line on top of it handed every cell a
  /// chip line and a gap it never draws, which cost a landscape iPad a whole
  /// row of books.
  ///
  /// The grid feeds this to the layout facet, so the catalog declares no width
  /// and no cell height of its own.
  static double extentFor(BuildContext context, double tileWidth) =>
      tileWidth / CarinaItemTile.coverAspectRatio +
      CarinaItemTile.stripHeight(context);

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final colors = context.carinaColors;
    final titleLine = CarinaTypography.fixedLineHeightOf(
      CarinaTypography.subheadline,
      scaler,
    );
    final mark = isOwned ? ownedLabel : null;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        enabled: onTap != null,
        // The source's own words plus the app's mark, in one label, so a
        // screen reader says the tile once.
        label: [entry.title, ?entry.author, ?mark].join(', '),
        child: InkWell(
          onTap: onTap,
          borderRadius: CarinaRadii.smAll,
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: CarinaItemTile.coverAspectRatio,
                  child: _cover(context, colors),
                ),
                const SizedBox(height: CarinaSpacing.sm),
                SizedBox(
                  height: CarinaChip.heightFor(scaler),
                  child: mark == null
                      ? null
                      : Text(
                          mark,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CarinaTypography.caption1.copyWith(
                            color: colors.tertiaryLabel,
                          ),
                        ),
                ),
                const SizedBox(height: CarinaSpacing.sm),
                SizedBox(
                  height: titleLine * 2,
                  child: Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: CarinaTypography.subheadline.copyWith(
                      color: colors.label,
                      height: CarinaTypography.fixedLineHeight,
                    ),
                  ),
                ),
                SizedBox(
                  height: CarinaTypography.fixedLineHeightOf(
                    CarinaTypography.footnote,
                    scaler,
                  ),
                  child: entry.author == null
                      ? null
                      : Text(
                          entry.author!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CarinaTypography.footnote.copyWith(
                            color: colors.secondaryLabel,
                            height: CarinaTypography.fixedLineHeight,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The cover at this grid's one decode size.
  ///
  /// The ceiling comes from the layout facet's tile constants and never from a
  /// laid-out box, so a cover scrolled past, rotated and reopened beside a
  /// pane is one image-cache entry.
  Widget _cover(BuildContext context, CarinaColorScheme colors) {
    final url = entry.coverUrl;
    final cache = imageCache;
    if (url == null || cache == null) return _generatedCover(colors);
    return ClipRRect(
      borderRadius: CarinaRadii.smAll,
      child: Image(
        image: ResizeImage(
          RemoteImage(url, cache: cache),
          height: tileDecodeHeight(
            MediaQuery.devicePixelRatioOf(context),
            imageAspectRatio: CarinaItemTile.coverAspectRatio,
            breakpoints: const CarinaBreakpoints(),
          ),
        ),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _generatedCover(colors),
      ),
    );
  }

  /// What a tile draws when the source published no cover, and what a cover
  /// that will not decode falls back to.
  Widget _generatedCover(CarinaColorScheme colors) => GeneratedCoverArt(
    title: entry.title,
    width: double.infinity,
    height: double.infinity,
    colors: colors,
  );
}
