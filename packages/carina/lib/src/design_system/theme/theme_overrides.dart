import 'package:flutter/material.dart';

import 'colors.dart';
import 'shadows.dart';

/// An app's partial token overrides, resolved against carina's defaults.
///
/// Tier 2 of carina's override model: one value object an app hands to its
/// theme instead of five separate parameters. Partiality comes from the
/// schemes' own `copyWith` — an app overriding a single colour writes
/// `CarinaColorScheme.light.copyWith(primary: brand)`, and everything it does
/// not name stays on carina's own token.
@immutable
class CarinaThemeOverrides {
  /// Creates an override set. Every field is optional; an absent one resolves
  /// to carina's own token.
  const CarinaThemeOverrides({
    this.lightColors,
    this.darkColors,
    this.lightShadows,
    this.darkShadows,
    this.textTheme,
  });

  /// No overrides — carina's own tokens, unmodified.
  static const CarinaThemeOverrides none = CarinaThemeOverrides();

  /// Palette for the light theme, or null for [CarinaColorScheme.light].
  final CarinaColorScheme? lightColors;

  /// Palette for the dark theme, or null for [CarinaColorScheme.dark].
  final CarinaColorScheme? darkColors;

  /// Shadow set for the light theme, or null for [CarinaShadowScheme.light].
  final CarinaShadowScheme? lightShadows;

  /// Shadow set for the dark theme, or null for [CarinaShadowScheme.dark].
  final CarinaShadowScheme? darkShadows;

  /// Applied to the [TextTheme] carina builds from its type tokens, after the
  /// resolved label colours are already on it.
  ///
  /// A function rather than a scheme because the type tokens are `const
  /// TextStyle` values on a static class: there is no field to override.
  final TextTheme Function(TextTheme base)? textTheme;

  /// The palette for [brightness] — the override if one was given, carina's
  /// own token otherwise.
  CarinaColorScheme colorsFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? darkColors ?? CarinaColorScheme.dark
      : lightColors ?? CarinaColorScheme.light;

  /// The shadow set for [brightness] — the override if one was given,
  /// carina's own token otherwise.
  CarinaShadowScheme shadowsFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? darkShadows ?? CarinaShadowScheme.dark
      : lightShadows ?? CarinaShadowScheme.light;

  /// [base] with [textTheme] applied, or [base] unchanged when none was given.
  TextTheme textThemeFrom(TextTheme base) => textTheme?.call(base) ?? base;
}
