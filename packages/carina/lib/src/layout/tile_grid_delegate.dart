import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'carina_breakpoints.dart';

/// Columns [width] logical pixels of grid is split into.
///
/// The same arithmetic `SliverGridDelegateWithMaxCrossAxisExtent` runs, so the
/// width the extent is computed from is the width it will hand out.
int tileColumnCount(
  double width, {
  CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
}) => math.max(
  1,
  (width / (breakpoints.maxTileWidth + breakpoints.columnGap)).ceil(),
);

/// Tile geometry for a fixed-max-width grid across [width] logical pixels.
///
/// [tileExtent] is handed the tile width the delegate will produce and returns
/// the cell's main-axis extent. Cells are sized this way rather than by a
/// fixed `childAspectRatio` because a tile's lower region often does not scale
/// with its width: one ratio can only fit one tile width and leaves dead space
/// at every other.
SliverGridDelegate tileGridDelegate(
  double width, {
  required double Function(double tileWidth) tileExtent,
  CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
}) {
  final columns = tileColumnCount(width, breakpoints: breakpoints);
  final tileWidth = (width - breakpoints.columnGap * (columns - 1)) / columns;
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: breakpoints.maxTileWidth,
    crossAxisSpacing: breakpoints.columnGap,
    mainAxisSpacing: breakpoints.rowGap,
    mainAxisExtent: tileExtent(tileWidth),
  );
}

/// Decode ceiling, in physical pixels, for every image drawn on this grid's
/// geometry at [devicePixelRatio].
///
/// Derived from the tile constants, not from a laid-out tile. [tileGridDelegate]
/// hands out a continuously varying tile width (a 699 pt region gives 5 columns
/// of 127.0 pt, a 1043 pt region gives 7 of 135.3 pt), and a ceiling computed
/// from that width keys a fresh `ResizeImage` entry on every reflow — a
/// rotation, a rail opening, a pane opening — so an image already in memory is
/// decoded again and both bitmaps stay resident.
///
/// A tile plus one gap is the widest tile the delegate can hand out at any
/// extent, so this never under-samples. The cost is over-decoding a narrow
/// tile by at most the ratio between that width and the tile's own.
int tileDecodeHeight(
  double devicePixelRatio, {
  required double imageAspectRatio,
  CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
}) =>
    ((breakpoints.maxTileWidth + breakpoints.columnGap) /
            imageAspectRatio *
            devicePixelRatio)
        .round();
