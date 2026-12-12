// Ported from komiro@carina-donor
// test/design_system/components/onboarding/ds_onboarding_overlay_test.dart
// lines 235-306, the `DSHandDrawnArrowPainter` group.
import 'package:carina/src/guidance/spotlight/hand_drawn_arrow_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HandDrawnArrowPainter', () {
    test('shouldRepaint returns true when start changes', () {
      final a = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.white,
      );
      final b = HandDrawnArrowPainter(
        start: const Offset(10, 10),
        end: const Offset(100, 100),
        color: Colors.white,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns true when end changes', () {
      final a = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.white,
      );
      final b = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(200, 200),
        color: Colors.white,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns true when color changes', () {
      final a = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.white,
      );
      final b = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.red,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns false when unchanged', () {
      final a = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.white,
      );
      final b = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.white,
      );
      expect(a.shouldRepaint(b), isFalse);
    });

    test('shouldRepaint returns true when flipCurve changes', () {
      final a = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.white,
      );
      final b = HandDrawnArrowPainter(
        start: Offset.zero,
        end: const Offset(100, 100),
        color: Colors.white,
        flipCurve: true,
      );
      expect(a.shouldRepaint(b), isTrue);
    });
  });
}
