import 'package:flutter/widgets.dart';

import '../design_system/theme/typography.dart';
import 'carina_breakpoints.dart';

/// The three shapes one window can get.
enum AdaptiveLayoutKind {
  /// One scrolling column: no rail, no detail pane.
  single,

  /// A navigation rail beside the grid; the detail region opens as a sheet or
  /// a route.
  railGrid,

  /// A navigation rail, the grid, and the detail region as a right-hand pane.
  railGridDetail,
}

/// What one window gets.
///
/// Widths are logical pixels; [gridWidth] is the number [tileGridDelegate] is
/// fed and the only width any grid is built from.
@immutable
class AdaptiveLayout {
  /// Creates a decided layout. Call [adaptiveLayoutFor] rather than this.
  const AdaptiveLayout({
    required this.kind,
    required this.railWidth,
    required this.detailWidth,
    required this.gridWidth,
  });

  /// The layout for the window [context] is being built in.
  ///
  /// `sizeOf` and `textScalerOf` are the aspect-scoped accessors, so a widget
  /// that reads this rebuilds when the window resizes or the text size changes
  /// and at no other time — a keyboard inset does not touch it. There is no
  /// InheritedWidget to mount: the rule is a function of two MediaQuery values
  /// and a value object.
  static AdaptiveLayout of(
    BuildContext context, {
    CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
  }) => adaptiveLayoutFor(
    MediaQuery.sizeOf(context),
    MediaQuery.textScalerOf(context),
    breakpoints: breakpoints,
  );

  /// Which of the three shapes this window got.
  final AdaptiveLayoutKind kind;

  /// Width of the navigation rail; 0 in the single-column band.
  final double railWidth;

  /// Width of the detail pane; 0 unless the detail region is a pane.
  final double detailWidth;

  /// Width left for the grid. Never negative, and never below one tile in a
  /// wide band.
  final double gridWidth;

  /// Whether this window is one scrolling column.
  bool get isSingleColumn => kind == AdaptiveLayoutKind.single;

  /// Whether the detail region is a pane rather than a sheet or a route.
  bool get hasDetail => kind == AdaptiveLayoutKind.railGridDetail;
}

/// The width at and above which the detail region may become a right-hand
/// pane: rail + divider + detail + divider + grid padding + three tiles.
///
/// 1196 at scale 1.0, 1536 at 1.5, 1876 at 2.0.
double detailPaneThreshold(
  TextScaler scaler, {
  CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
}) =>
    _scaled(breakpoints.railWidth, scaler) +
    breakpoints.dividerWidth +
    _scaled(breakpoints.detailWidth, scaler) +
    breakpoints.dividerWidth +
    breakpoints.gridPadding +
    breakpoints.minGridWidth;

/// The height at and above which the detail region may become a pane.
///
/// 387.75 at scale 1.0, 441.625 at 1.5, 495.5 at 2.0.
///
/// A window wide enough for a pane but shorter than this keeps the rail and
/// the grid and opens the detail as a sheet — Android freeform hands out
/// 1280 x 360, where a pane would be a detail page with no room to start.
double detailPaneHeightFloor(
  TextScaler scaler, {
  CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
}) =>
    breakpoints.detailFixedHeight +
    _scaled(breakpoints.detailScalingHeight, scaler);

/// The one rule. [window] is the window, not the screen and not the device.
AdaptiveLayout adaptiveLayoutFor(
  Size window,
  TextScaler scaler, {
  CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
}) {
  final rail = _scaled(breakpoints.railWidth, scaler);
  final railGridWidth =
      window.width - rail - breakpoints.dividerWidth - breakpoints.gridPadding;

  // Below the band, or — at a large text scaler — wide enough on paper but
  // with less than one tile left beside the rail. A 600-point window at
  // TextScaler.linear(2.0) computes -33 here; it is a single-column layout,
  // not a negative grid.
  if (window.width < breakpoints.compactMaxWidth ||
      railGridWidth < breakpoints.maxTileWidth) {
    return AdaptiveLayout(
      kind: AdaptiveLayoutKind.single,
      railWidth: 0,
      detailWidth: 0,
      gridWidth: window.width,
    );
  }

  final fitsDetail =
      window.width >= detailPaneThreshold(scaler, breakpoints: breakpoints) &&
      window.height >= detailPaneHeightFloor(scaler, breakpoints: breakpoints);
  if (!fitsDetail) {
    return AdaptiveLayout(
      kind: AdaptiveLayoutKind.railGrid,
      railWidth: rail,
      detailWidth: 0,
      gridWidth: railGridWidth,
    );
  }

  final detail = _scaled(breakpoints.detailWidth, scaler);
  return AdaptiveLayout(
    kind: AdaptiveLayoutKind.railGridDetail,
    railWidth: rail,
    detailWidth: detail,
    // The same subtraction as window - rail - detail - 2 dividers - padding,
    // written once so the two wide bands cannot drift.
    gridWidth: railGridWidth - detail - breakpoints.dividerWidth,
  );
}

/// Scales a point constant the way the design system scales its own: through
/// the body type size at the active scaler.
double _scaled(double points, TextScaler scaler) =>
    points *
    scaler.scale(CarinaTypography.body.fontSize!) /
    CarinaTypography.body.fontSize!;
