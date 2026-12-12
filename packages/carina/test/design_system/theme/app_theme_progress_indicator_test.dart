import 'package:carina/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaTheme progressIndicatorTheme', () {
    test('light theme draws a track that is not the fill', () {
      final progress = CarinaTheme.light().progressIndicatorTheme;

      expect(progress.linearTrackColor, isNotNull);
      expect(progress.linearTrackColor, isNot(progress.color));
      expect(progress.linearTrackColor, isNot(CarinaColorScheme.light.primary));
    });

    test('dark theme draws a track that is not the fill', () {
      final progress = CarinaTheme.dark().progressIndicatorTheme;

      expect(progress.linearTrackColor, isNotNull);
      expect(progress.linearTrackColor, isNot(progress.color));
      expect(progress.linearTrackColor, isNot(CarinaColorScheme.dark.primary));
    });

    test('the track is the palette tint surface, the fill the primary', () {
      expect(
        CarinaTheme.light().progressIndicatorTheme.linearTrackColor,
        CarinaColorScheme.light.tertiaryBackground,
      );
      expect(
        CarinaTheme.light().progressIndicatorTheme.color,
        CarinaColorScheme.light.primary,
      );
      expect(
        CarinaTheme.dark().progressIndicatorTheme.linearTrackColor,
        CarinaColorScheme.dark.tertiaryBackground,
      );
    });

    test('the sepia palette holds the same invariant', () {
      expect(
        CarinaColorScheme.sepia.tertiaryBackground,
        isNot(CarinaColorScheme.sepia.primary),
      );
    });
  });
}
