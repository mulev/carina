import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';
import 'radii.dart';
import 'theme_overrides.dart';
import 'typography.dart';

/// Carina's [ThemeData], assembled from the token set and an app's overrides.
abstract final class CarinaTheme {
  /// The light theme, with [overrides] resolved against carina's own tokens.
  static ThemeData light({
    CarinaThemeOverrides overrides = CarinaThemeOverrides.none,
  }) => _build(
    brightness: Brightness.light,
    overrides: overrides,
    systemOverlayStyle: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  /// The dark theme, with [overrides] resolved against carina's own tokens.
  static ThemeData dark({
    CarinaThemeOverrides overrides = CarinaThemeOverrides.none,
  }) => _build(
    brightness: Brightness.dark,
    overrides: overrides,
    systemOverlayStyle: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  static ThemeData _build({
    required Brightness brightness,
    required CarinaThemeOverrides overrides,
    required SystemUiOverlayStyle systemOverlayStyle,
  }) {
    final colors = overrides.colorsFor(brightness);
    final shadows = overrides.shadowsFor(brightness);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: Colors.white,
        secondary: colors.primary,
        onSecondary: Colors.white,
        error: colors.destructive,
        onError: Colors.white,
        surface: colors.background,
        onSurface: colors.label,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.tertiaryBackground,
      ),
      scaffoldBackgroundColor: colors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.label,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: systemOverlayStyle,
        titleTextStyle: CarinaTypography.headline.copyWith(color: colors.label),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.secondaryBackground,
        shape: RoundedRectangleBorder(
          borderRadius: CarinaRadii.xlAll,
          side: BorderSide(color: colors.separator, width: 0.5),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.secondaryBackground,
        shape: RoundedRectangleBorder(
          borderRadius: CarinaRadii.lgAll,
          side: BorderSide(color: colors.separator, width: 0.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.secondaryBackground,
        contentTextStyle: CarinaTypography.callout.copyWith(
          color: colors.label,
        ),
        actionTextColor: colors.primary,
        shape: RoundedRectangleBorder(
          borderRadius: CarinaRadii.lgAll,
          side: BorderSide(color: colors.separator, width: 0.5),
        ),
        elevation: 8,
      ),
      dividerTheme: DividerThemeData(color: colors.separator, thickness: 0.5),
      textTheme: overrides.textThemeFrom(_textTheme(colors)),
      extensions: [colors, shadows],
    );
  }

  static TextTheme _textTheme(CarinaColorScheme colors) => TextTheme(
    displayLarge: CarinaTypography.largeTitle.copyWith(color: colors.label),
    displayMedium: CarinaTypography.title1.copyWith(color: colors.label),
    displaySmall: CarinaTypography.title2.copyWith(color: colors.label),
    headlineLarge: CarinaTypography.title2.copyWith(color: colors.label),
    headlineMedium: CarinaTypography.title3.copyWith(color: colors.label),
    headlineSmall: CarinaTypography.headline.copyWith(color: colors.label),
    titleLarge: CarinaTypography.title3.copyWith(color: colors.label),
    titleMedium: CarinaTypography.headline.copyWith(color: colors.label),
    titleSmall: CarinaTypography.subheadline.copyWith(color: colors.label),
    bodyLarge: CarinaTypography.body.copyWith(color: colors.label),
    bodyMedium: CarinaTypography.callout.copyWith(color: colors.label),
    bodySmall: CarinaTypography.footnote.copyWith(color: colors.secondaryLabel),
    labelLarge: CarinaTypography.headline.copyWith(color: colors.label),
    labelMedium: CarinaTypography.subheadline.copyWith(color: colors.label),
    labelSmall: CarinaTypography.caption1.copyWith(
      color: colors.secondaryLabel,
    ),
  );
}
