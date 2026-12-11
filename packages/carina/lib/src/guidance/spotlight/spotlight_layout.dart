import 'package:flutter/widgets.dart';

import '../../design_system/theme/radii.dart';
import '../../design_system/theme/spacing.dart';
import 'spotlight_step.dart';

/// Space kept around a secondary target, which is lit rather than explained.
const EdgeInsets _secondaryPadding = EdgeInsets.all(6);

/// Where every part of one spotlight step is drawn.
class SpotlightMetrics {
  /// The geometry of one step, as [SpotlightLayout.of] computed it.
  const SpotlightMetrics({
    required this.screenSize,
    required this.paddedRect,
    required this.secondaryPaddedRect,
    required this.cutoutRRect,
    required this.secondaryCutoutRRect,
    required this.annotationTop,
    required this.annotationLeft,
    required this.annotationRight,
    required this.arrowStart,
    required this.arrowEnd,
    required this.settling,
  });

  /// The window this step is drawn in.
  final Size screenSize;

  /// The primary target's bounds plus the step's padding, or null when the
  /// step lights a circle or its target is not laid out.
  final Rect? paddedRect;

  /// The secondary target's bounds plus a fixed padding, or null.
  final Rect? secondaryPaddedRect;

  /// The hole cut for the primary target.
  final RRect? cutoutRRect;

  /// The hole cut for the secondary target.
  final RRect? secondaryCutoutRRect;

  /// Top edge of the annotation box.
  final double annotationTop;

  /// Inset of the annotation box from the leading edge.
  final double annotationLeft;

  /// Inset of the annotation box from the trailing edge.
  final double annotationRight;

  /// Where the arrow leaves the annotation box.
  final Offset arrowStart;

  /// Where the arrow lands, beside the target.
  final Offset arrowEnd;

  /// True while a bounds-shaped step is waiting for its target to stop
  /// moving. Everything the geometry would place is suppressed until it is
  /// false, because a hole in the wrong place is worse than no hole.
  final bool settling;
}

/// Computes a step's geometry.
///
/// Pure: no [BuildContext], no render objects. The caller resolves the target
/// rects from their keys and hands them over, which is what makes every row
/// of the arithmetic answerable without pumping a widget.
abstract final class SpotlightLayout {
  /// The geometry of [step] on a screen of [screenSize].
  ///
  /// [settled] is the caller's "the target has stopped moving" signal. It
  /// only matters to a bounds-shaped step: a circle is centred on the target
  /// and reads the same either way.
  static SpotlightMetrics of({
    required SpotlightStep step,
    required Size screenSize,
    required Rect? targetBounds,
    required Rect? secondaryTargetBounds,
    required bool settled,
  }) {
    final isBoundsShape = step.spotlightShape == SpotlightShape.roundedRect;
    final settling = !settled && isBoundsShape;
    final useRoundedRect = isBoundsShape && !settling;
    final center = targetBounds?.center ?? Offset.zero;

    final bounds = useRoundedRect ? targetBounds : null;
    final paddedRect = bounds == null
        ? null
        : step.spotlightPadding.inflateRect(bounds);
    final cutoutRRect = paddedRect == null
        ? null
        : RRect.fromRectAndRadius(
            paddedRect,
            Radius.circular(step.spotlightBorderRadius),
          );

    final secondaryBounds = useRoundedRect ? secondaryTargetBounds : null;
    final secondaryPaddedRect = secondaryBounds == null
        ? null
        : _secondaryPadding.inflateRect(secondaryBounds);
    final secondaryCutoutRRect = secondaryPaddedRect == null
        ? null
        : RRect.fromRectAndRadius(
            secondaryPaddedRect,
            const Radius.circular(CarinaRadii.md),
          );

    final annotationTop = _annotationTop(
      step,
      center,
      screenSize,
      targetBounds,
      secondaryTargetBounds,
    );
    final positionalIsBelow = annotationTop > center.dy;
    final (annotationLeft, annotationRight) = _annotationHBounds(
      step,
      screenSize,
      center,
      paddedRect,
      secondaryTargetBounds,
    );
    final arrowStart = _arrowStart(
      step,
      screenSize,
      annotationTop,
      annotationLeft,
      annotationRight,
      positionalIsBelow,
    );

    return SpotlightMetrics(
      screenSize: screenSize,
      paddedRect: paddedRect,
      secondaryPaddedRect: secondaryPaddedRect,
      cutoutRRect: cutoutRRect,
      secondaryCutoutRRect: secondaryCutoutRRect,
      annotationTop: annotationTop,
      annotationLeft: annotationLeft,
      annotationRight: annotationRight,
      arrowStart: arrowStart,
      arrowEnd: _arrowEnd(
        step,
        center,
        paddedRect,
        arrowStart,
        positionalIsBelow,
      ),
      settling: settling,
    );
  }

  /// Places the sentence above, below or beside the target.
  ///
  /// The box is taken to be 60pt tall here whatever the step declares:
  /// [SpotlightStep.annotationHeight] is the arrow's estimate of where the
  /// box ends, and letting it move the box as well would drag a long sentence
  /// away from the thing it explains.
  static double _annotationTop(
    SpotlightStep step,
    Offset center,
    Size screen,
    Rect? targetBounds,
    Rect? secondaryTargetBounds,
  ) {
    const annotationHeight = 60.0;

    if (step.annotationPosition == SpotlightAnnotationPosition.right ||
        step.annotationPosition == SpotlightAnnotationPosition.left) {
      final anchorDy = secondaryTargetBounds?.center.dy ?? center.dy;
      return anchorDy - annotationHeight / 2 + step.annotationVerticalShift;
    }

    if (step.annotationPosition == SpotlightAnnotationPosition.above) {
      final topEdge = step.spotlightShape == SpotlightShape.roundedRect
          ? (targetBounds?.top ?? center.dy) - step.spotlightPadding.top
          : center.dy - step.spotlightRadius;
      return topEdge -
          annotationHeight -
          CarinaSpacing.md +
          step.annotationVerticalShift;
    }

    if (step.annotationPosition == SpotlightAnnotationPosition.below) {
      final bottomEdge = step.spotlightShape == SpotlightShape.roundedRect
          ? (targetBounds?.bottom ?? center.dy) + step.spotlightPadding.bottom
          : center.dy + step.spotlightRadius;
      return bottomEdge + CarinaSpacing.md + step.annotationVerticalShift;
    }

    final spaceBelow = screen.height - center.dy - step.spotlightRadius;
    if (spaceBelow > annotationHeight + CarinaSpacing.lg) {
      return center.dy +
          step.spotlightRadius +
          CarinaSpacing.md +
          step.annotationVerticalShift;
    }
    return center.dy -
        step.spotlightRadius -
        annotationHeight -
        CarinaSpacing.md +
        step.annotationVerticalShift;
  }

  /// The (left, right) insets of the annotation box.
  ///
  /// A side position anchors beside the target; everything else falls back to
  /// the step's alignment.
  static (double, double) _annotationHBounds(
    SpotlightStep step,
    Size screen,
    Offset center,
    Rect? paddedRect,
    Rect? secondaryTargetBounds,
  ) {
    if (step.annotationPosition == SpotlightAnnotationPosition.right) {
      final anchorRect = secondaryTargetBounds == null
          ? paddedRect
          : step.spotlightPadding.inflateRect(secondaryTargetBounds);
      final spotlightRight =
          anchorRect?.right ?? (center.dx + step.spotlightRadius);
      return (spotlightRight + CarinaSpacing.xl, CarinaSpacing.lg);
    }
    if (step.annotationPosition == SpotlightAnnotationPosition.left) {
      final anchorRect = secondaryTargetBounds == null
          ? paddedRect
          : step.spotlightPadding.inflateRect(secondaryTargetBounds);
      final spotlightLeft =
          anchorRect?.left ?? (center.dx - step.spotlightRadius);
      return (
        CarinaSpacing.lg,
        screen.width - spotlightLeft + CarinaSpacing.xl,
      );
    }
    return switch (step.annotationAlignment) {
      SpotlightAnnotationAlignment.start => (
        CarinaSpacing.lg,
        screen.width * 0.55,
      ),
      SpotlightAnnotationAlignment.end => (
        screen.width * 0.55,
        CarinaSpacing.lg,
      ),
      SpotlightAnnotationAlignment.center => (
        CarinaSpacing.lg,
        CarinaSpacing.lg,
      ),
    };
  }

  static Offset _arrowStart(
    SpotlightStep step,
    Size screenSize,
    double annotationTop,
    double annotationLeft,
    double annotationRight,
    bool positionalIsBelow,
  ) {
    final annotationRightEdge = screenSize.width - annotationRight;
    final annotationMidX = (annotationLeft + annotationRightEdge) / 2;

    if (step.annotationPosition == SpotlightAnnotationPosition.right ||
        step.annotationPosition == SpotlightAnnotationPosition.left) {
      if (step.arrowAboveAnnotation) {
        return Offset(annotationMidX, annotationTop);
      }
      return Offset(
        annotationMidX,
        annotationTop + step.annotationHeight + CarinaSpacing.xxl,
      );
    }

    final arrowStartX = switch (step.arrowAnchor) {
      SpotlightArrowAnchor.leading => annotationLeft + CarinaSpacing.md,
      SpotlightArrowAnchor.trailing => annotationRightEdge - CarinaSpacing.md,
      SpotlightArrowAnchor.center => annotationMidX,
    };

    if (positionalIsBelow) {
      return Offset(arrowStartX, annotationTop - CarinaSpacing.xs);
    }
    return Offset(
      arrowStartX,
      annotationTop + step.annotationHeight + CarinaSpacing.xs,
    );
  }

  static Offset _arrowEnd(
    SpotlightStep step,
    Offset center,
    Rect? paddedRect,
    Offset arrowStart,
    bool positionalIsBelow,
  ) {
    if (step.arrowDirection == SpotlightArrowDirection.left) {
      return paddedRect == null
          ? Offset(
              center.dx + step.spotlightRadius + CarinaSpacing.sm,
              center.dy,
            )
          : Offset(paddedRect.right + CarinaSpacing.sm, center.dy);
    }
    if (step.arrowDirection == SpotlightArrowDirection.right) {
      return paddedRect == null
          ? Offset(
              center.dx - step.spotlightRadius - CarinaSpacing.sm,
              center.dy,
            )
          : Offset(paddedRect.left - CarinaSpacing.sm, center.dy);
    }

    final endAtBottom = switch (step.arrowDirection) {
      SpotlightArrowDirection.up => true,
      SpotlightArrowDirection.down => false,
      SpotlightArrowDirection.left ||
      SpotlightArrowDirection.right => positionalIsBelow,
    };

    if (paddedRect != null) {
      return Offset(
        paddedRect.center.dx,
        endAtBottom
            ? paddedRect.bottom + CarinaSpacing.sm
            : paddedRect.top - CarinaSpacing.sm,
      );
    }

    // No rect to clear: land on the circle's edge, on the line back to the
    // sentence, so the arrow reads as touching what it points at.
    final directionToText = (arrowStart - center).direction;
    return center +
        Offset.fromDirection(
          directionToText,
          step.spotlightRadius + CarinaSpacing.sm,
        );
  }
}
