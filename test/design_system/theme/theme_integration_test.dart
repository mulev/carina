import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

/// One override object an app would hand to carina, naming both brightnesses.
final _overrides = CarinaThemeOverrides(
  lightColors: CarinaColorScheme.light.copyWith(
    primary: const Color(0xFF112233),
  ),
  darkColors: CarinaColorScheme.dark.copyWith(primary: const Color(0xFF445566)),
  lightShadows: const CarinaShadowScheme(card: [], elevated: []),
  darkShadows: const CarinaShadowScheme(
    card: [BoxShadow(color: Color(0xFF000000), blurRadius: 2)],
    elevated: [],
  ),
);

void main() {
  testWidgets('the light mount reads the overridden tokens back', (
    tester,
  ) async {
    late CarinaColorScheme colors;
    late CarinaShadowScheme shadows;

    await pumpCarinaApp(
      tester,
      overrides: _overrides,
      child: Builder(
        builder: (context) {
          colors = context.carinaColors;
          shadows = context.carinaShadows;
          return const SizedBox();
        },
      ),
    );

    expect(colors.primary, const Color(0xFF112233));
    expect(colors.background, CarinaColorScheme.light.background);
    expect(shadows, same(_overrides.lightShadows));
  });

  testWidgets('the dark mount reads the dark side of the same overrides', (
    tester,
  ) async {
    late CarinaColorScheme colors;
    late CarinaShadowScheme shadows;

    await pumpCarinaApp(
      tester,
      brightness: Brightness.dark,
      overrides: _overrides,
      child: Builder(
        builder: (context) {
          colors = context.carinaColors;
          shadows = context.carinaShadows;
          return const SizedBox();
        },
      ),
    );

    expect(colors.primary, const Color(0xFF445566));
    expect(colors.background, CarinaColorScheme.dark.background);
    expect(shadows, same(_overrides.darkShadows));
  });

  testWidgets('an override leaves the type scale and edge-to-edge bars alone', (
    tester,
  ) async {
    final key = await pumpCarinaApp(tester, overrides: _overrides);
    final theme = Theme.of(key.currentContext!);

    expect(theme.textTheme.bodyLarge!.fontSize, CarinaTypography.body.fontSize);
    expect(theme.textTheme.bodyLarge!.color, CarinaColorScheme.light.label);

    final overlay = theme.appBarTheme.systemOverlayStyle!;
    expect(overlay.statusBarColor, Colors.transparent);
    expect(overlay.systemNavigationBarColor, Colors.transparent);
    expect(overlay.systemNavigationBarDividerColor, Colors.transparent);
    expect(overlay.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('the dark mount keeps its own overlay icon brightness', (
    tester,
  ) async {
    final key = await pumpCarinaApp(
      tester,
      brightness: Brightness.dark,
      overrides: _overrides,
    );
    final overlay = Theme.of(
      key.currentContext!,
    ).appBarTheme.systemOverlayStyle!;

    expect(overlay.statusBarIconBrightness, Brightness.light);
    expect(overlay.systemNavigationBarIconBrightness, Brightness.light);
  });

  testWidgets('with no overrides the mount carries carina\'s own tokens', (
    tester,
  ) async {
    late CarinaColorScheme colors;

    await pumpCarinaApp(
      tester,
      child: Builder(
        builder: (context) {
          colors = context.carinaColors;
          return const SizedBox();
        },
      ),
    );

    expect(colors, same(CarinaColorScheme.light));
  });
}
