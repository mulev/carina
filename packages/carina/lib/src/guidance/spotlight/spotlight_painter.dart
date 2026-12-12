import 'package:flutter/material.dart';

/// Paints a tinted backdrop with holes cut for the spotlit targets.
///
/// One path with [PathFillType.evenOdd], so the holes are a property of the
/// tint rather than widgets drawn over it: nothing can land between the
/// backdrop and the thing it is lighting up.
class SpotlightPainter extends CustomPainter {
  /// A tint of [tintOpacity] with a hole at [center].
  const SpotlightPainter({
    required this.center,
    required this.radius,
    required this.tintOpacity,
    this.cutoutRRect,
    this.noCutout = false,
    this.extraCutouts,
  });

  /// Centre of the circular cutout.
  final Offset center;

  /// Radius of the circular cutout.
  final double radius;

  /// How dark the backdrop is, 0 to 1.
  final double tintOpacity;

  /// When non-null, cuts a rounded rectangle instead of a circle.
  final RRect? cutoutRRect;

  /// When true, paints a full tint with no hole at all — the state a step
  /// sits in while its target's position is still settling.
  final bool noCutout;

  /// More rounded-rect holes, cut alongside the first.
  final List<RRect>? extraCutouts;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: tintOpacity);
    final path = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    if (!noCutout) {
      if (cutoutRRect != null) {
        path.addRRect(cutoutRRect!);
      } else {
        path.addOval(Rect.fromCircle(center: center, radius: radius));
      }
      for (final rrect in extraCutouts ?? const <RRect>[]) {
        path.addRRect(rrect);
      }
      path.fillType = PathFillType.evenOdd;
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SpotlightPainter oldDelegate) =>
      center != oldDelegate.center ||
      radius != oldDelegate.radius ||
      tintOpacity != oldDelegate.tintOpacity ||
      cutoutRRect != oldDelegate.cutoutRRect ||
      noCutout != oldDelegate.noCutout ||
      extraCutouts != oldDelegate.extraCutouts;
}
