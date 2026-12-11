import 'package:flutter/rendering.dart';

/// Paints a curved arrow from a start point to a target point.
///
/// The bow is what makes it read as drawn by hand rather than as a straight
/// connector: a quadratic through a control point offset perpendicular to the
/// line, with the arrowhead taken from the tangent at the tip.
class HandDrawnArrowPainter extends CustomPainter {
  /// An arrow from [start] to [end], in [color].
  const HandDrawnArrowPainter({
    required this.start,
    required this.end,
    required this.color,
    this.flipCurve = false,
  });

  /// Where the arrow leaves the annotation box.
  final Offset start;

  /// Where the arrow lands, beside the target.
  final Offset end;

  /// The stroke colour.
  final Color color;

  /// Mirrors the bow, for an arrow whose default curve crosses its target.
  final bool flipCurve;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    // Control point: perpendicular offset for a natural curve.
    final mid = (start + end) / 2;
    final delta = end - start;
    final factor = flipCurve ? -0.2 : 0.2;
    final control = mid + Offset(-delta.dy, delta.dx) * factor;

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(path, paint);

    // Arrowhead: two short lines from the tip.
    final angle = (end - control).direction;
    const len = 14.0;
    const spread = 0.5; // ~30 degrees
    final tip1 = end - Offset.fromDirection(angle - spread, len);
    final tip2 = end - Offset.fromDirection(angle + spread, len);

    final arrow = Path()
      ..moveTo(tip1.dx, tip1.dy)
      ..lineTo(end.dx, end.dy)
      ..lineTo(tip2.dx, tip2.dy);
    canvas.drawPath(arrow, paint);
  }

  @override
  bool shouldRepaint(HandDrawnArrowPainter old) =>
      start != old.start ||
      end != old.end ||
      color != old.color ||
      flipCurve != old.flipCurve;
}
