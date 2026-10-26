// Ported from komiro@carina-donor
// test/design_system/components/onboarding/ds_onboarding_overlay_test.dart
// lines 115-233, the `DSSpotlightPainter` group.
import 'package:carina/src/guidance/spotlight/spotlight_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SpotlightPainter', () {
    test('shouldRepaint returns true when center changes', () {
      final a = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
      );
      final b = SpotlightPainter(
        center: const Offset(1, 1),
        radius: 44,
        tintOpacity: 0.72,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns true when radius changes', () {
      final a = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
      );
      final b = SpotlightPainter(
        center: Offset.zero,
        radius: 50,
        tintOpacity: 0.72,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns true when tintOpacity changes', () {
      final a = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
      );
      final b = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.5,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns false when unchanged', () {
      final a = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
      );
      final b = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
      );
      expect(a.shouldRepaint(b), isFalse);
    });

    test('shouldRepaint returns true when cutoutRRect changes', () {
      final a = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
        cutoutRRect: RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, 20, 200, 50),
          const Radius.circular(12),
        ),
      );
      final b = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
        cutoutRRect: RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, 20, 220, 60),
          const Radius.circular(12),
        ),
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint returns true when noCutout changes', () {
      final a = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
        noCutout: true,
      );
      final b = SpotlightPainter(
        center: Offset.zero,
        radius: 44,
        tintOpacity: 0.72,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test(
      'shouldRepaint returns false when cutoutRRect and noCutout unchanged',
      () {
        final rrect = RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, 20, 200, 50),
          const Radius.circular(12),
        );
        final a = SpotlightPainter(
          center: Offset.zero,
          radius: 44,
          tintOpacity: 0.72,
          cutoutRRect: rrect,
          noCutout: true,
        );
        final b = SpotlightPainter(
          center: Offset.zero,
          radius: 44,
          tintOpacity: 0.72,
          cutoutRRect: rrect,
          noCutout: true,
        );
        expect(a.shouldRepaint(b), isFalse);
      },
    );
  });
}
