import 'package:flutter/material.dart';

/// Semantic colour scheme that adapts to light/dark mode.
///
/// Access via `context.carinaColors.X`, which throws a descriptive [StateError]
/// when the extension is missing. Reading it off `Theme.of(context)` directly
/// bypasses that guard.
@immutable
class CarinaColorScheme extends ThemeExtension<CarinaColorScheme> {
  /// Creates a palette. Every role is required: a scheme with a hole in it
  /// resolves to a Material default somewhere downstream, silently.
  const CarinaColorScheme({
    required this.primary,
    required this.destructive,
    required this.warning,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.background,
    required this.secondaryBackground,
    required this.tertiaryBackground,
    required this.separator,
    required this.fill,
    required this.systemGreen,
  });

  /// Light mode colour scheme (Apple HIG inspired).
  static const light = CarinaColorScheme(
    primary: Color(0xFF007AFF),
    destructive: Color(0xFFFF3B30),
    warning: Color(0xFFFF9500),
    label: Color(0xFF000000),
    secondaryLabel: Color(0x993C3C43),
    tertiaryLabel: Color(0x4D3C3C43),
    background: Color(0xFFFFFFFF),
    secondaryBackground: Color(0xFFF2F2F7),
    tertiaryBackground: Color(0xFFE5E5EA),
    separator: Color(0xFFC6C6C8),
    fill: Color(0xFF787880),
    systemGreen: Color(0xFF34C759),
  );

  /// Dark mode colour scheme (Apple HIG inspired).
  static const dark = CarinaColorScheme(
    primary: Color(0xFF0A84FF),
    destructive: Color(0xFFFF453A),
    warning: Color(0xFFFF9F0A),
    label: Color(0xFFFFFFFF),
    secondaryLabel: Color(0x99EBEBF5),
    tertiaryLabel: Color(0x4DEBEBF5),
    background: Color(0xFF000000),
    secondaryBackground: Color(0xFF1C1C1E),
    tertiaryBackground: Color(0xFF1C1C1E),
    separator: Color(0xFF38383A),
    fill: Color(0xFF787880),
    systemGreen: Color(0xFF30D158),
  );

  /// Sepia colour scheme (warm reading theme).
  static const sepia = CarinaColorScheme(
    primary: Color(0xFF8B7355),
    destructive: Color(0xFFB85450),
    warning: Color(0xFFB8860B),
    label: Color(0xFF5B4636),
    secondaryLabel: Color(0x995B4636),
    tertiaryLabel: Color(0x4D5B4636),
    background: Color(0xFFF5E6C8),
    secondaryBackground: Color(0xFFEED9B6),
    tertiaryBackground: Color(0xFFE5CEA2),
    separator: Color(0xFFD4C4A8),
    fill: Color(0xFF8B7355),
    systemGreen: Color(0xFF5A8C45),
  );

  /// Semi-transparent track for a progress bar drawn over an item's cover.
  ///
  /// Static because cover art is theme-independent: black at 15%.
  static const Color progressBarTrack = Color(0x26000000);

  /// Solid backdrop for the progress strip on an item cover, for guaranteed
  /// contrast against any image: black at 60%.
  static const Color progressBarScrim = Color(0x99000000);

  /// Primary action colour (iOS blue).
  final Color primary;

  /// Destructive action colour (iOS red).
  final Color destructive;

  /// Warning colour (iOS orange).
  final Color warning;

  /// Primary text colour.
  final Color label;

  /// Secondary text colour (60% opacity).
  final Color secondaryLabel;

  /// Tertiary text colour (30% opacity).
  final Color tertiaryLabel;

  /// Primary background colour.
  final Color background;

  /// Secondary background colour (grouped content).
  final Color secondaryBackground;

  /// Tertiary background colour (elevated floating surfaces, e.g. FAB pills).
  final Color tertiaryBackground;

  /// Separator line colour.
  final Color separator;

  /// Fill colour for tinted backgrounds.
  final Color fill;

  /// System green — success and positive states (iOS system green).
  final Color systemGreen;

  @override
  CarinaColorScheme copyWith({
    Color? primary,
    Color? destructive,
    Color? warning,
    Color? label,
    Color? secondaryLabel,
    Color? tertiaryLabel,
    Color? background,
    Color? secondaryBackground,
    Color? tertiaryBackground,
    Color? separator,
    Color? fill,
    Color? systemGreen,
  }) => CarinaColorScheme(
    primary: primary ?? this.primary,
    destructive: destructive ?? this.destructive,
    warning: warning ?? this.warning,
    label: label ?? this.label,
    secondaryLabel: secondaryLabel ?? this.secondaryLabel,
    tertiaryLabel: tertiaryLabel ?? this.tertiaryLabel,
    background: background ?? this.background,
    secondaryBackground: secondaryBackground ?? this.secondaryBackground,
    tertiaryBackground: tertiaryBackground ?? this.tertiaryBackground,
    separator: separator ?? this.separator,
    fill: fill ?? this.fill,
    systemGreen: systemGreen ?? this.systemGreen,
  );

  @override
  CarinaColorScheme lerp(CarinaColorScheme? other, double t) {
    if (other == null) return this;
    return CarinaColorScheme(
      primary: Color.lerp(primary, other.primary, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      label: Color.lerp(label, other.label, t)!,
      secondaryLabel: Color.lerp(secondaryLabel, other.secondaryLabel, t)!,
      tertiaryLabel: Color.lerp(tertiaryLabel, other.tertiaryLabel, t)!,
      background: Color.lerp(background, other.background, t)!,
      secondaryBackground: Color.lerp(
        secondaryBackground,
        other.secondaryBackground,
        t,
      )!,
      tertiaryBackground: Color.lerp(
        tertiaryBackground,
        other.tertiaryBackground,
        t,
      )!,
      separator: Color.lerp(separator, other.separator, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      systemGreen: Color.lerp(systemGreen, other.systemGreen, t)!,
    );
  }
}

/// Convenient access to the [CarinaColorScheme] on the enclosing theme.
extension CarinaColorSchemeExtension on BuildContext {
  /// The palette the enclosing [ThemeData] carries.
  ///
  /// The getter is `carinaColors`, not `colors`. An app that defines its own
  /// `extension on BuildContext { ... get colors }` and also imports carina
  /// would have two extension members named `colors` in scope, which Dart
  /// reports as an ambiguous extension member access at every call site.
  /// `colors` is the most common app-level `BuildContext` helper there is, so
  /// the prefix is not optional.
  ///
  /// Throws a [StateError] naming the missing extension when the theme was
  /// built without it — a silent fallback to Material's own colours is harder
  /// to spot than a thrown error.
  CarinaColorScheme get carinaColors {
    final scheme = Theme.of(this).extension<CarinaColorScheme>();
    if (scheme == null) {
      throw StateError(
        'No CarinaColorScheme in the widget tree. The enclosing ThemeData was '
        'built without it. Wrap this widget in a MaterialApp using '
        'CarinaTheme.light() or CarinaTheme.dark(), or add '
        'CarinaColorScheme.light to ThemeData.extensions.',
      );
    }
    return scheme;
  }
}
