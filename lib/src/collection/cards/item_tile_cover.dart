import 'dart:io';

import 'package:flutter/material.dart';

import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../design_system/theme/shadows.dart';
import '../../design_system/theme/spacing.dart';
import '../../items/cover_source.dart';

/// Cover visual of a collection tile.
///
/// Decodes a [FileCover] at the pixel size of the box this widget is laid out
/// in, never at the publisher's resolution: a 1600x2400 cover costs 15.36 MB
/// decoded full-size and fills a tile that shows 145k pixels. The ceiling comes
/// from the laid-out constraints rather than a constant, so it cannot drift
/// from the grid delegate's arithmetic.
///
/// Must be laid out inside a bounded-height box — see [_decodeHeight].
class ItemTileCover extends StatelessWidget {
  /// Creates the cover visual for a tile.
  const ItemTileCover({
    super.key,
    this.cover,
    this.progress,
    this.isCompleted = false,
    this.coverKey,
    this.placeholder,
  });

  /// The art to draw.
  ///
  /// Only [FileCover] draws here — a collection tile draws a cover the app
  /// already has on disk. Any other variant, and null, draw the card's own
  /// surface; a row's thumbnail is the widget that resolves remote art.
  final CoverSource? cover;

  /// 0.0–1.0, drawn as a strip across the foot of the art. Null hides the
  /// strip. Carina owns the strip; the app owns the number.
  final double? progress;

  /// Desaturates the art through [completedFilter]. The app decides what
  /// "done" means for its domain.
  final bool isCompleted;

  /// Key applied to the cover container, so a guidance tip can spotlight the
  /// art without the metadata strip beneath it.
  final GlobalKey? coverKey;

  /// Drawn over the card's own surface when there is no art: no cover file, or
  /// one that failed to decode. Null draws that surface alone — the glyph that
  /// says "nothing here" belongs to the app's domain, not to a framework.
  final Widget? placeholder;

  /// The desaturation applied to a completed item's art. Exposed so an app
  /// that draws its own cover surface matches the collection grid.
  static const ColorFilter completedFilter = ColorFilter.matrix(<double>[
    0.5276, 0.4291, 0.0433, 0, 0, //
    0.1276, 0.8291, 0.0433, 0, 0, //
    0.1276, 0.4291, 0.4433, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final shadows = context.carinaShadows;
    final path = cover is FileCover ? (cover! as FileCover).path : null;
    // The backdrop under a missing cover is the card's own surface — the
    // colour main's cover container carried (`ds_book_cover.dart:47-54` at
    // `3eb75a2e`). `fill` is a mid-grey in every palette and was never the
    // surface a tile sat on.
    final surface = colors.secondaryBackground;
    final fallback = ColoredBox(color: surface, child: placeholder);

    Widget art = LayoutBuilder(
      builder: (context, constraints) => Container(
        key: coverKey,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: CarinaRadii.mdAll,
          boxShadow: shadows.card,
        ),
        child: ClipRRect(
          borderRadius: CarinaRadii.mdAll,
          child: Stack(
            children: [
              if (path != null)
                Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  cacheHeight: _decodeHeight(context, constraints),
                  errorBuilder: (context, error, stackTrace) => fallback,
                )
              else
                Positioned.fill(child: fallback),
              if (progress != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: CarinaSpacing.progressBarStrip,
                  child: _progressBar(context, progress!),
                ),
            ],
          ),
        ),
      ),
    );

    if (isCompleted) {
      art = ColorFiltered(colorFilter: completedFilter, child: art);
    }

    // Art only. The tile composes the item's label, progress included.
    return ExcludeSemantics(child: art);
  }

  /// Physical pixels of the laid-out cover box's height — the decode ceiling.
  ///
  /// The floor of 1 keeps a degenerate zero-height layout away from
  /// `ResizeImage`'s `height > 0` assertion. An unbounded height has no ceiling
  /// to derive and cannot render `height: double.infinity` either, so it is an
  /// assertion rather than a fallback.
  static int _decodeHeight(BuildContext context, BoxConstraints constraints) {
    assert(
      constraints.hasBoundedHeight,
      'ItemTileCover needs a bounded height: the decode ceiling is derived '
      'from constraints.maxHeight.',
    );
    final pixels =
        (constraints.maxHeight * MediaQuery.devicePixelRatioOf(context))
            .round();
    return pixels < 1 ? 1 : pixels;
  }

  Widget _progressBar(BuildContext context, double value) => Container(
    color: CarinaColorScheme.progressBarScrim,
    child: FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: value.clamp(0.0, 1.0),
      child: Container(color: context.carinaColors.primary),
    ),
  );
}
