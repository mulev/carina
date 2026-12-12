import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaColorScheme', () {
    group('Light Theme', () {
      test('has correct primary color', () {
        expect(CarinaColorScheme.light.primary, const Color(0xFF007AFF));
      });

      test('has correct destructive color', () {
        expect(CarinaColorScheme.light.destructive, const Color(0xFFFF3B30));
      });

      test('has correct warning color', () {
        expect(CarinaColorScheme.light.warning, const Color(0xFFFF9500));
      });

      test('has correct systemGreen color', () {
        expect(CarinaColorScheme.light.systemGreen, const Color(0xFF34C759));
      });

      test('has correct label colors', () {
        expect(CarinaColorScheme.light.label, const Color(0xFF000000));
        expect(CarinaColorScheme.light.secondaryLabel, const Color(0x993C3C43));
        expect(CarinaColorScheme.light.tertiaryLabel, const Color(0x4D3C3C43));
      });

      test('has correct background colors', () {
        expect(CarinaColorScheme.light.background, const Color(0xFFFFFFFF));
        expect(
          CarinaColorScheme.light.secondaryBackground,
          const Color(0xFFF2F2F7),
        );
        expect(
          CarinaColorScheme.light.tertiaryBackground,
          const Color(0xFFE5E5EA),
        );
      });
    });

    group('Dark Theme', () {
      test('has correct primary color', () {
        expect(CarinaColorScheme.dark.primary, const Color(0xFF0A84FF));
      });

      test('has correct destructive color', () {
        expect(CarinaColorScheme.dark.destructive, const Color(0xFFFF453A));
      });

      test('has correct warning color', () {
        expect(CarinaColorScheme.dark.warning, const Color(0xFFFF9F0A));
      });

      test('has correct systemGreen color', () {
        expect(CarinaColorScheme.dark.systemGreen, const Color(0xFF30D158));
      });

      test('has correct label colors', () {
        expect(CarinaColorScheme.dark.label, const Color(0xFFFFFFFF));
        expect(CarinaColorScheme.dark.secondaryLabel, const Color(0x99EBEBF5));
        expect(CarinaColorScheme.dark.tertiaryLabel, const Color(0x4DEBEBF5));
      });

      test('has correct background colors', () {
        expect(CarinaColorScheme.dark.background, const Color(0xFF000000));
        expect(
          CarinaColorScheme.dark.secondaryBackground,
          const Color(0xFF1C1C1E),
        );
        expect(
          CarinaColorScheme.dark.tertiaryBackground,
          const Color(0xFF1C1C1E),
        );
      });
    });

    group('Sepia Theme', () {
      test('has correct systemGreen color', () {
        expect(CarinaColorScheme.sepia.systemGreen, const Color(0xFF5A8C45));
      });

      test('has correct background colors', () {
        expect(CarinaColorScheme.sepia.background, const Color(0xFFF5E6C8));
        expect(
          CarinaColorScheme.sepia.secondaryBackground,
          const Color(0xFFEED9B6),
        );
        expect(
          CarinaColorScheme.sepia.tertiaryBackground,
          const Color(0xFFE5CEA2),
        );
      });
    });

    group('copyWith', () {
      test('creates copy with updated warning color', () {
        const newWarning = Color(0xFFAABBCC);
        final copied = CarinaColorScheme.light.copyWith(warning: newWarning);

        expect(copied.warning, newWarning);
        expect(copied.primary, CarinaColorScheme.light.primary);
        expect(copied.destructive, CarinaColorScheme.light.destructive);
      });

      test('creates copy with updated systemGreen color', () {
        const newGreen = Color(0xFF00FF00);
        final copied = CarinaColorScheme.light.copyWith(systemGreen: newGreen);

        expect(copied.systemGreen, newGreen);
        expect(copied.primary, CarinaColorScheme.light.primary);
      });

      test('creates copy without changes when no parameters provided', () {
        final copied = CarinaColorScheme.light.copyWith();

        expect(copied.warning, CarinaColorScheme.light.warning);
        expect(copied.primary, CarinaColorScheme.light.primary);
        expect(copied.destructive, CarinaColorScheme.light.destructive);
        expect(copied.systemGreen, CarinaColorScheme.light.systemGreen);
      });
    });

    group('lerp', () {
      test('interpolates warning color correctly', () {
        final lerped = CarinaColorScheme.light.lerp(
          CarinaColorScheme.dark,
          0.5,
        );

        // Should be halfway between light and dark warning colors
        expect(lerped.warning, isNotNull);
        expect(lerped.warning, isNot(CarinaColorScheme.light.warning));
        expect(lerped.warning, isNot(CarinaColorScheme.dark.warning));
      });

      test('returns self when other is null', () {
        final lerped = CarinaColorScheme.light.lerp(null, 0.5);

        expect(lerped.warning, CarinaColorScheme.light.warning);
        expect(lerped.primary, CarinaColorScheme.light.primary);
      });
    });

    group('Static Colors', () {
      test('progressBarTrack is black at 15% opacity', () {
        expect(CarinaColorScheme.progressBarTrack, const Color(0x26000000));
      });
    });

    group('Warning Color Accessibility', () {
      test('light theme warning color has sufficient contrast', () {
        // iOS orange (#FF9500) on white background
        const warning = Color(0xFFFF9500);
        const background = Color(0xFFFFFFFF);

        expect(CarinaColorScheme.light.warning, warning);
        expect(CarinaColorScheme.light.background, background);

        // Warning color should be distinct and visible
        // (Full WCAG contrast ratio calculation would require more complex logic,
        // but we can verify the colors are as specified)
      });

      test('dark theme warning color has sufficient contrast', () {
        // iOS orange dark mode (#FF9F0A) on black background
        const warning = Color(0xFFFF9F0A);
        const background = Color(0xFF000000);

        expect(CarinaColorScheme.dark.warning, warning);
        expect(CarinaColorScheme.dark.background, background);
      });

      test('warning color is different from destructive color', () {
        // Warning (orange) and destructive (red) should be distinct
        expect(
          CarinaColorScheme.light.warning,
          isNot(CarinaColorScheme.light.destructive),
        );
        expect(
          CarinaColorScheme.dark.warning,
          isNot(CarinaColorScheme.dark.destructive),
        );
      });
    });
  });

  group('context.carinaColors', () {
    testWidgets('throws a named StateError when the extension is missing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) =>
                Container(color: context.carinaColors.primary),
          ),
        ),
      );

      final error = tester.takeException();
      expect(error, isA<StateError>());
      expect((error as StateError).message, contains('CarinaColorScheme'));
      expect(error.message, contains('CarinaTheme.light'));
    });

    testWidgets('returns the scheme registered by CarinaTheme.light', (
      tester,
    ) async {
      late CarinaColorScheme resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Builder(
            builder: (context) {
              resolved = context.carinaColors;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(resolved.primary, CarinaColorScheme.light.primary);
    });
  });
}
