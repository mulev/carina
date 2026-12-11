import 'package:flutter/material.dart' show kToolbarHeight;
import 'package:flutter/widgets.dart';

import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// Every threshold carina's layout rules read, in logical pixels.
///
/// One value object rather than a scatter of top-level constants, so an app
/// can move a band without forking the rule that reads it. Override tier 1: an
/// app passes its own instance through `CarinaConfig`, or directly to
/// [adaptiveLayoutFor], [tileGridDelegate] and [WindowOrientationLock.install].
@immutable
class CarinaBreakpoints {
  /// Creates the thresholds, defaulting to carina's own.
  const CarinaBreakpoints({
    this.compactMaxWidth = 600,
    this.tabletShortestSide = 600,
    this.railWidth = 300,
    this.detailWidth = 380,
    this.dividerWidth = 1,
    this.gridPadding = 32,
    this.maxTileWidth = 150,
    this.columnGap = 16,
    this.rowGap = 24,
    this.minGridColumns = 3,
    this.detailFixedHeight = kToolbarHeight + 224,
    this.detailScalingHeight =
        CarinaSpacing.minTouchTarget +
        3 * 17 * CarinaTypography.fixedLineHeight,
  });

  /// The width below which the window is one scrolling column.
  ///
  /// Read from the window's width, never its shortest side: a 1000 x 500
  /// window is as wide as a tablet and gets the rail.
  final double compactMaxWidth;

  /// The shortest side at and above which the *device* may rotate freely.
  ///
  /// A different question from [compactMaxWidth], which is about the window.
  final double tabletShortestSide;

  /// Width of the navigation rail at a text scale of 1.0.
  ///
  /// Scales with the reader's text size, which is why [detailPaneThreshold] is
  /// a sum rather than a constant.
  final double railWidth;

  /// Width of the detail pane at a text scale of 1.0, scaling with text as
  /// [railWidth] does.
  final double detailWidth;

  /// One hairline between two regions. Does not scale with text.
  final double dividerWidth;

  /// The grid's horizontal padding. Does not scale with text.
  final double gridPadding;

  /// Target maximum width of one tile. Tiles are a fixed size at every text
  /// scale.
  final double maxTileWidth;

  /// Horizontal gap between two tiles.
  final double columnGap;

  /// Vertical gap between two rows of tiles.
  final double rowGap;

  /// The narrowest grid a detail pane is allowed to leave behind, in tiles.
  final int minGridColumns;

  /// What a detail pane needs vertically before it beats a sheet, in the part
  /// that does not scale: app bar, header and the gaps around them.
  ///
  /// Carina cannot know an app's detail header, so this is one tunable number
  /// rather than a sum of named constants — an app whose detail page has no
  /// cover lowers it and gets the pane in shorter windows.
  final double detailFixedHeight;

  /// The text-sized half of that floor: one touch target and three lines of
  /// body text.
  final double detailScalingHeight;

  /// Whether a device showing a [window] this size may rotate freely.
  bool isTablet(Size window) => window.shortestSide >= tabletShortestSide;

  /// The narrowest grid a detail pane may leave behind: [minGridColumns] tiles
  /// and the gaps between them.
  double get minGridWidth =>
      minGridColumns * maxTileWidth + (minGridColumns - 1) * columnGap;
}
