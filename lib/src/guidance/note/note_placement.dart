import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design_system/components/anchored_menu_layout.dart';
import '../../design_system/theme/spacing.dart';

/// How a note is anchored to its target: clear of one of its edges.
enum NoteAnchor {
  /// Below the target's bottom edge.
  below,

  /// Above the target's top edge.
  above,
}

/// Places a note inside the box it is laid out in, minus its obstructions.
///
/// The clamp lives here, once: a note cannot render behind docked app content
/// because there is no code path that positions it there. The caller resolves
/// where the note *wants* to sit — [left] and [anchorY] — and this decides
/// where it may.
///
/// The bounds come from the layout rather than from a parameter, so the box
/// this clamps against cannot disagree with the box the child is placed in.
/// Both [left] and [anchorY] are therefore read in that box's coordinates,
/// not the window's.
class NotePlacement extends SingleChildLayoutDelegate {
  /// Places a note of at most [maxChildWidth] against [anchorY].
  const NotePlacement({
    required this.obstructions,
    required this.maxChildWidth,
    required this.left,
    required this.anchorY,
    required this.anchor,
  });

  /// Space the note may not render into.
  final EdgeInsets obstructions;

  /// The widest box the note may be given.
  final double maxChildWidth;

  /// Where the note wants to sit before the clamp has its say.
  final double left;

  /// The target edge the note is anchored to.
  final double anchorY;

  /// Which side of [anchorY] the note sits on.
  final NoteAnchor anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(0, maxChildWidth),
        maxHeight: math.max(
          0,
          constraints.biggest.height - obstructions.vertical,
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    clampToBounds(
      left,
      obstructions.left,
      size.width - obstructions.right - childSize.width,
    ),
    clampToBounds(
      _topFor(childSize),
      obstructions.top,
      size.height - obstructions.bottom - childSize.height,
    ),
  );

  double _topFor(Size childSize) => switch (anchor) {
    NoteAnchor.below => anchorY + CarinaSpacing.sm,
    NoteAnchor.above => anchorY - CarinaSpacing.sm - childSize.height,
  };

  @override
  bool shouldRelayout(NotePlacement old) =>
      obstructions != old.obstructions ||
      maxChildWidth != old.maxChildWidth ||
      left != old.left ||
      anchorY != old.anchorY ||
      anchor != old.anchor;
}
