import 'package:flutter/material.dart';

import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../design_system/theme/typography.dart';

/// Cover art for an item whose source published no image.
///
/// A function of [title] alone: the same title draws the same colour and the
/// same initials on every device and every launch. Nothing is fetched, nothing
/// is cached, nothing is random.
///
/// Decorative by construction — the art is wrapped in [ExcludeSemantics], so a
/// screen reader hears the card's own label and never a second copy of the
/// title's first two letters.
class GeneratedCoverArt extends StatelessWidget {
  /// Creates art for [title], filling a [width] by [height] slot.
  const GeneratedCoverArt({
    required this.title,
    required this.width,
    required this.height,
    required this.colors,
    super.key,
  });

  /// The item's title, as the app wrote it. The only input to the art.
  final String title;

  /// The slot's width. `double.infinity` means "the box my parent gives me".
  final double width;

  /// The slot's height. `double.infinity` means "the box my parent gives me" —
  /// a grid tile is sized by its `AspectRatio`, not by this widget.
  final double height;

  /// The active scheme, passed rather than read off the context: both callers
  /// already hold one, and passing it makes this widget testable against
  /// light, dark and sepia without three pumps of three themes.
  final CarinaColorScheme colors;

  /// Lightness the derived background is pinned to. Fixing it is what turns
  /// contrast into a property: the band keeps every hue far enough from the
  /// middle that one end of the theme's own range always clears 4.5:1.
  static const double _lightThemeBand = 0.82;
  static const double _darkThemeBand = 0.22;

  /// Initials are drawn at this fraction of the slot's height, so a 60x80 row
  /// thumbnail and a tablet tile read as the same piece of art.
  static const double _glyphHeightFraction = 0.34;

  static final RegExp _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);
  static final RegExp _whitespace = RegExp(r'\s+');

  @override
  Widget build(BuildContext context) {
    final background = _background();
    final initials = _initials();
    final glyphColor = _onColor(background);
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: CarinaRadii.smAll,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: Text(
                initials,
                maxLines: 1,
                // Art, not copy: at a 310% accessibility scale the glyphs
                // would otherwise leave a 60x80 slot entirely.
                textScaler: TextScaler.noScaling,
                style: CarinaTypography.title2.copyWith(
                  fontSize: _glyphSize(constraints.maxHeight),
                  color: glyphColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Falls back to the type ramp's own size under an unbounded parent, where
  /// a fraction of the height would be infinite.
  double _glyphSize(double boxHeight) => boxHeight.isFinite
      ? boxHeight * _glyphHeightFraction
      : CarinaTypography.title2.fontSize!;

  /// The theme's accent, rotated to the title's hue and pinned to the band.
  Color _background() {
    final seed = HSLColor.fromColor(colors.primary);
    final band = colors.background.computeLuminance() < 0.5
        ? _darkThemeBand
        : _lightThemeBand;
    return seed
        .withHue((seed.hue + _hueOffset()) % 360)
        .withLightness(band)
        .toColor();
  }

  /// A hue the title alone decides.
  ///
  /// Deliberately not [String.hashCode]: it is not promised to be stable
  /// across Dart releases or platforms. The mask keeps each product exact in a
  /// 53-bit double, so every backend computes the same number.
  double _hueOffset() {
    var hash = 0;
    for (final unit in title.trim().codeUnits) {
      hash = (hash * 31 + unit) & 0x3FFFFFFF;
    }
    return (hash % 360).toDouble();
  }

  /// The first letter of each of the first two words that have one.
  ///
  /// A word is meaningful here when it contains a letter or a digit, so
  /// `"— The Odyssey"` reads `TO`. No stop-word list: that would be
  /// language-specific, and this art is drawn for 51 of them.
  String _initials() {
    final initials = StringBuffer();
    var taken = 0;
    for (final word in title.split(_whitespace)) {
      final first = _letterOrDigit.firstMatch(word);
      if (first == null) continue;
      // One code point per word, even where uppercasing lengthens the string
      // (German ß uppercases to SS) or the letter is outside the BMP.
      initials.writeCharCode(first[0]!.toUpperCase().runes.first);
      if (++taken == 2) break;
    }
    return initials.toString();
  }

  /// Whichever end of the theme's own range reads on [background].
  ///
  /// Scored by WCAG contrast ratio, not luminance distance: at the light
  /// band a saturated blue sits nearer white in raw difference and still
  /// gives it only 2.3:1, against 9.2:1 for black.
  Color _onColor(Color background) =>
      _contrast(colors.label, background) >=
          _contrast(colors.background, background)
      ? colors.label
      : colors.background;

  static double _contrast(Color a, Color b) {
    final first = a.computeLuminance();
    final second = b.computeLuminance();
    final lighter = first > second ? first : second;
    final darker = first > second ? second : first;
    return (lighter + 0.05) / (darker + 0.05);
  }
}
