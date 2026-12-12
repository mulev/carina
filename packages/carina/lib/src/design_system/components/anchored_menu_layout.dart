import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/spacing.dart';

/// Keeps [value] within a range that may have collapsed — a screen narrower
/// than the card leaves nothing to choose between, and the low bound wins.
double clampToBounds(double value, double low, double high) =>
    value.clamp(low, math.max(low, high));

/// Places an anchored card inside the screen's bounds on both axes.
///
/// A [SingleChildLayoutDelegate] rather than a `Positioned`, because where the
/// card's trailing edge lands is only knowable once the child has been
/// measured, and a delegate is what receives that measurement.
///
/// Both axes clamp. Horizontally, because a toolbar's *trailing* buttons sit
/// at the left edge in every right-to-left locale, where a card drawn
/// leftwards from the button runs off the screen. Vertically, because a button
/// low on the screen leaves no room beneath it in any locale: below the button
/// is the preference, above it the fallback, and the clamp catches the screen
/// that fits neither.
class CarinaAnchoredMenuLayout extends SingleChildLayoutDelegate {
  /// Anchors a card to [buttonPosition].
  const CarinaAnchoredMenuLayout({required this.buttonPosition});

  /// The button's bounding box, in global coordinates.
  final Rect buttonPosition;

  /// Smallest gap kept between the card and any screen edge.
  static const double _edgeMargin = CarinaSpacing.sm;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      // Loose: the card still sizes itself, it just may not outgrow the
      // screen.
      BoxConstraints.loose(
        Size(
          math.max(0, constraints.maxWidth - _edgeMargin * 2),
          math.max(0, constraints.maxHeight - _edgeMargin * 2),
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final dx = clampToBounds(
      buttonPosition.right - childSize.width,
      _edgeMargin,
      size.width - _edgeMargin - childSize.width,
    );

    // Below the button is where the card belongs; above it is the fallback,
    // so the card keeps pointing at the control that opened it instead of
    // sliding over the toolbar.
    final below = buttonPosition.bottom + CarinaSpacing.xs;
    final lowestTop = size.height - _edgeMargin - childSize.height;
    final dy = below <= lowestTop
        ? below
        : clampToBounds(
            buttonPosition.top - CarinaSpacing.xs - childSize.height,
            _edgeMargin,
            lowestTop,
          );

    return Offset(dx, dy);
  }

  @override
  bool shouldRelayout(CarinaAnchoredMenuLayout oldDelegate) =>
      oldDelegate.buttonPosition != buttonPosition;
}
