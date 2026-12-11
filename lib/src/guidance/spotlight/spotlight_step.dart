import 'package:flutter/widgets.dart';

/// Which way the arrow points, from the annotation box to the target.
enum SpotlightArrowDirection {
  /// Up, so the arrow ends under the target.
  up,

  /// Down, so the arrow ends above the target.
  down,

  /// Left, so the arrow ends beside the target's trailing edge.
  left,

  /// Right, so the arrow ends beside the target's leading edge.
  right,
}

/// What the hole in the backdrop looks like.
enum SpotlightShape {
  /// A circle of the step's radius, centred on the target.
  circle,

  /// The target's own bounds, padded and rounded.
  roundedRect,
}

/// Where a step's sentence sits relative to its target.
enum SpotlightAnnotationPosition {
  /// Below the target when there is room under it, above it otherwise.
  auto,

  /// Always above the target.
  above,

  /// Always below the target.
  below,

  /// Beside the target, on the trailing side.
  right,

  /// Beside the target, on the leading side.
  left,
}

/// How a step's sentence is aligned across the screen.
enum SpotlightAnnotationAlignment {
  /// Pinned to the leading side, over about half the width.
  start,

  /// Spanning the width between the gutters.
  center,

  /// Pinned to the trailing side, over about half the width.
  end,
}

/// Where the arrow departs from the annotation box.
enum SpotlightArrowAnchor {
  /// From the box's horizontal midpoint.
  center,

  /// From the box's leading edge.
  leading,

  /// From the box's trailing edge.
  trailing,
}

/// One step of a spotlight sequence: what is lit, what is said, and how the
/// two are joined.
class SpotlightStep {
  /// A step pointing [arrowDirection] from [annotationText] to [targetKey].
  const SpotlightStep({
    required this.targetKey,
    required this.annotationText,
    required this.arrowDirection,
    this.spotlightRadius = 44.0,
    this.spotlightShape = SpotlightShape.circle,
    this.spotlightPadding = EdgeInsets.zero,
    this.spotlightBorderRadius = 12.0,
    this.annotationPosition = SpotlightAnnotationPosition.auto,
    this.annotationAlignment = SpotlightAnnotationAlignment.center,
    this.arrowAnchor = SpotlightArrowAnchor.center,
    this.arrowFlipCurve = false,
    this.annotationVerticalShift = 0.0,
    this.arrowAboveAnnotation = false,
    this.annotationHeight = 60.0,
    this.showArrow = true,
    this.showSpotlight = true,
    this.customContent,
    this.navArrowVerticalPosition = 0.5,
    this.onActivated,
    this.onDeactivated,
    this.secondaryTargetKey,
    this.recognizeSwipe = false,
  });

  /// The key of the widget this step lights up.
  final GlobalKey targetKey;

  /// This step's sentence, already resolved: carina never supplies copy.
  final String annotationText;

  /// Which way the arrow points, from the annotation box to the target.
  final SpotlightArrowDirection arrowDirection;

  /// Radius of the circular cutout. Defaults to 44 — one touch target.
  final double spotlightRadius;

  /// Shape of the cutout. [SpotlightShape.circle] uses [spotlightRadius];
  /// [SpotlightShape.roundedRect] reads the target widget's own bounds.
  final SpotlightShape spotlightShape;

  /// Extra space around the target bounds, for a rounded-rect cutout.
  final EdgeInsets spotlightPadding;

  /// Corner radius of a rounded-rect cutout.
  final double spotlightBorderRadius;

  /// Forces the sentence above, below or beside the target.
  final SpotlightAnnotationPosition annotationPosition;

  /// How the sentence is aligned across the screen.
  final SpotlightAnnotationAlignment annotationAlignment;

  /// Where the arrow departs from the annotation box.
  final SpotlightArrowAnchor arrowAnchor;

  /// Mirrors the curve so it bows the other way. Worth setting when the
  /// arrow travels mostly sideways and the default bow crosses the target.
  final bool arrowFlipCurve;

  /// Moves the sentence after its position has been decided. Positive is
  /// down.
  final double annotationVerticalShift;

  /// For a side position, departs the arrow from above the annotation box
  /// rather than below it.
  final bool arrowAboveAnnotation;

  /// How tall the annotation box is taken to be when placing the arrow.
  /// Raise it for a step whose sentence wraps onto more lines.
  final double annotationHeight;

  /// Whether this step draws its arrow.
  final bool showArrow;

  /// Whether this step cuts a hole in the backdrop. With no hole, a tap
  /// anywhere on the backdrop advances.
  final bool showSpotlight;

  /// A widget drawn above the backdrop and below the sentence — a gesture
  /// demonstration, say. Wrapped in an [IgnorePointer]: it takes no taps.
  final Widget? customContent;

  /// Where the back and forward affordances sit, as a fraction of screen
  /// height.
  final double navArrowVerticalPosition;

  /// Called when this step takes the screen. The slot an app expands a
  /// control through, so the thing being explained is actually visible.
  final VoidCallback? onActivated;

  /// Called when this step loses the screen, forward or back.
  final VoidCallback? onDeactivated;

  /// A second widget to light up, cut out beside the first.
  final GlobalKey? secondaryTargetKey;

  /// Whether a horizontal swipe on the backdrop moves between steps.
  final bool recognizeSwipe;
}
