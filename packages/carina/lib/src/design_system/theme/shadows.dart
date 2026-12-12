import 'package:flutter/material.dart';

/// Elevation shadow sets that adapt to light/dark mode.
///
/// Access via `context.carinaShadows.X`, which throws a descriptive [StateError]
/// when the extension is missing. Reading it off `Theme.of(context)` directly
/// bypasses that guard.
@immutable
class CarinaShadowScheme extends ThemeExtension<CarinaShadowScheme> {
  /// Creates a shadow set.
  const CarinaShadowScheme({required this.card, required this.elevated});

  /// Light mode shadows.
  static const light = CarinaShadowScheme(
    card: [
      BoxShadow(color: Color(0x0A000000), blurRadius: 1, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x1A000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
    elevated: [
      BoxShadow(color: Color(0x0F000000), blurRadius: 2, offset: Offset(0, 2)),
      BoxShadow(color: Color(0x26000000), blurRadius: 16, offset: Offset(0, 8)),
    ],
  );

  /// Dark mode shadows — stronger opacity, for visibility on dark backgrounds.
  static const dark = CarinaShadowScheme(
    card: [
      BoxShadow(color: Color(0x40000000), blurRadius: 1, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x60000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
    elevated: [
      BoxShadow(color: Color(0x50000000), blurRadius: 2, offset: Offset(0, 2)),
      BoxShadow(color: Color(0x70000000), blurRadius: 16, offset: Offset(0, 8)),
    ],
  );

  /// Subtle dual-layer shadow for cards.
  final List<BoxShadow> card;

  /// Stronger shadow for floating buttons, modals and elevated surfaces.
  final List<BoxShadow> elevated;

  @override
  CarinaShadowScheme copyWith({
    List<BoxShadow>? card,
    List<BoxShadow>? elevated,
  }) => CarinaShadowScheme(
    card: card ?? this.card,
    elevated: elevated ?? this.elevated,
  );

  @override
  CarinaShadowScheme lerp(CarinaShadowScheme? other, double t) {
    if (other == null) return this;
    return CarinaShadowScheme(
      card: BoxShadow.lerpList(card, other.card, t)!,
      elevated: BoxShadow.lerpList(elevated, other.elevated, t)!,
    );
  }
}

/// Convenient access to the [CarinaShadowScheme] on the enclosing theme.
extension CarinaShadowSchemeExtension on BuildContext {
  /// The shadow set the enclosing [ThemeData] carries.
  ///
  /// The getter is `carinaShadows`, not `shadows`, prefixed for the same
  /// reason as [CarinaColorSchemeExtension.carinaColors].
  ///
  /// Throws a [StateError] naming the missing extension when the theme was
  /// built without it.
  CarinaShadowScheme get carinaShadows {
    final scheme = Theme.of(this).extension<CarinaShadowScheme>();
    if (scheme == null) {
      throw StateError(
        'No CarinaShadowScheme in the widget tree. The enclosing ThemeData '
        'was built without it. Wrap this widget in a MaterialApp using '
        'CarinaTheme.light() or CarinaTheme.dark(), or add '
        'CarinaShadowScheme.light to ThemeData.extensions.',
      );
    }
    return scheme;
  }
}
