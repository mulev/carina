import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaThemeOverrides.none', () {
    test('resolves colours to carina defaults on both brightnesses', () {
      expect(
        CarinaThemeOverrides.none.colorsFor(Brightness.light),
        same(CarinaColorScheme.light),
      );
      expect(
        CarinaThemeOverrides.none.colorsFor(Brightness.dark),
        same(CarinaColorScheme.dark),
      );
    });

    test('resolves shadows to carina defaults on both brightnesses', () {
      expect(
        CarinaThemeOverrides.none.shadowsFor(Brightness.light),
        same(CarinaShadowScheme.light),
      );
      expect(
        CarinaThemeOverrides.none.shadowsFor(Brightness.dark),
        same(CarinaShadowScheme.dark),
      );
    });

    test('returns the text theme it was given, unchanged', () {
      const base = TextTheme(bodyLarge: TextStyle(fontSize: 17));

      expect(CarinaThemeOverrides.none.textThemeFrom(base), same(base));
    });
  });

  group('a partial override', () {
    test('leaves the brightness it does not name on the default', () {
      final overrides = CarinaThemeOverrides(
        lightColors: CarinaColorScheme.light.copyWith(
          primary: const Color(0xFF112233),
        ),
      );

      expect(
        overrides.colorsFor(Brightness.light).primary,
        const Color(0xFF112233),
      );
      expect(
        overrides.colorsFor(Brightness.dark),
        same(CarinaColorScheme.dark),
      );
    });

    test('changes only the field copyWith names', () {
      final overridden = CarinaColorScheme.light.copyWith(
        primary: const Color(0xFF112233),
      );
      final colors = CarinaThemeOverrides(
        lightColors: overridden,
      ).colorsFor(Brightness.light);

      expect(colors.primary, const Color(0xFF112233));
      expect(colors.destructive, CarinaColorScheme.light.destructive);
      expect(colors.label, CarinaColorScheme.light.label);
      expect(colors.background, CarinaColorScheme.light.background);
      expect(colors.systemGreen, CarinaColorScheme.light.systemGreen);
    });

    test('resolves shadows per brightness the same way', () {
      const custom = CarinaShadowScheme(card: [], elevated: []);
      const overrides = CarinaThemeOverrides(darkShadows: custom);

      expect(overrides.shadowsFor(Brightness.dark), same(custom));
      expect(
        overrides.shadowsFor(Brightness.light),
        same(CarinaShadowScheme.light),
      );
    });

    test('runs the text theme function over carina\'s own text theme', () {
      const base = TextTheme(bodyLarge: TextStyle(fontSize: 17));
      final overrides = CarinaThemeOverrides(
        textTheme: (base) =>
            base.copyWith(bodyLarge: const TextStyle(fontSize: 42)),
      );

      expect(overrides.textThemeFrom(base).bodyLarge!.fontSize, 42);
    });
  });

  group('CarinaTheme with overrides', () {
    test('puts the overridden schemes in ThemeData.extensions', () {
      final colors = CarinaColorScheme.light.copyWith(
        primary: const Color(0xFF112233),
      );
      const shadows = CarinaShadowScheme(card: [], elevated: []);
      final theme = CarinaTheme.light(
        overrides: CarinaThemeOverrides(
          lightColors: colors,
          lightShadows: shadows,
        ),
      );

      expect(theme.extension<CarinaColorScheme>(), same(colors));
      expect(theme.extension<CarinaShadowScheme>(), same(shadows));
    });

    test('the overridden primary reaches the Material colour scheme', () {
      final theme = CarinaTheme.dark(
        overrides: CarinaThemeOverrides(
          darkColors: CarinaColorScheme.dark.copyWith(
            primary: const Color(0xFF112233),
          ),
        ),
      );

      expect(theme.colorScheme.primary, const Color(0xFF112233));
      expect(theme.progressIndicatorTheme.color, const Color(0xFF112233));
    });

    test('the text theme override runs last, over the resolved labels', () {
      final theme = CarinaTheme.light(
        overrides: CarinaThemeOverrides(
          textTheme: (base) =>
              base.copyWith(bodyLarge: base.bodyLarge!.copyWith(fontSize: 42)),
        ),
      );

      expect(theme.textTheme.bodyLarge!.fontSize, 42);
      expect(theme.textTheme.bodyLarge!.color, CarinaColorScheme.light.label);
    });
  });
}
