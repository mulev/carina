import 'package:flutter/material.dart';

/// Apple-inspired type scale.
///
/// Drawn with the platform font — San Francisco on iOS, Roboto on Android.
/// Carina bundles no font and depends on no font package; an app that wants a
/// different face supplies it through `CarinaThemeOverrides.textTheme`.
abstract final class CarinaTypography {
  static const String _fontFamily = '.SF Pro Text';

  /// Line box factor for text whose height a layout must predict rather than
  /// measure — an item card's title and subtitle, and the grid cell sized
  /// around them. Pinning it here keeps that arithmetic independent of
  /// whichever font the platform resolves (SF Pro Text, Roboto).
  static const double fixedLineHeight = 1.25;

  /// Rendered height of one line of [style] at [scaler], with the line box
  /// pinned to [fixedLineHeight].
  ///
  /// Measured through a [TextPainter] instead of multiplied out: the engine
  /// rounds a line box to whole logical pixels, so `fontSize * 1.25` comes out
  /// up to a pixel short — and a layout sized from that number pays the
  /// difference as clipped text.
  ///
  /// Cached by the parts of the style that change the answer — the scaled size
  /// and the font it resolves through. With [fixedLineHeight] set the line box
  /// is a function of those alone, and the callers are a grid delegate and a
  /// card build, both on the relayout path, where building an engine paragraph
  /// per frame would be pure waste.
  static double fixedLineHeightOf(TextStyle style, TextScaler scaler) {
    final size = scaler.scale(style.fontSize!);
    final key = (size, style.fontFamily, style.fontFamilyFallback?.join());
    return _lineBoxes.putIfAbsent(key, () {
      final painter = TextPainter(
        text: TextSpan(
          style: style.copyWith(fontSize: size, height: fixedLineHeight),
        ),
        textDirection: TextDirection.ltr,
      );
      final height = painter.preferredLineHeight;
      painter.dispose();
      return height;
    });
  }

  static final Map<(double, String?, String?), double> _lineBoxes = {};

  /// Large title: 34pt bold.
  static const TextStyle largeTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 34,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.37,
  );

  /// Title 1: 28pt bold.
  static const TextStyle title1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.36,
  );

  /// Title 2: 22pt bold.
  static const TextStyle title2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.35,
  );

  /// Title 3: 20pt semibold.
  static const TextStyle title3 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.38,
  );

  /// Headline: 17pt semibold.
  static const TextStyle headline = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.41,
  );

  /// Body: 17pt regular.
  static const TextStyle body = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.normal,
    letterSpacing: -0.41,
  );

  /// Callout: 16pt regular.
  static const TextStyle callout = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.normal,
    letterSpacing: -0.32,
  );

  /// Subheadline: 15pt regular.
  static const TextStyle subheadline = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.normal,
    letterSpacing: -0.24,
  );

  /// Footnote: 13pt regular.
  static const TextStyle footnote = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.normal,
    letterSpacing: -0.08,
  );

  /// Caption 1: 12pt regular.
  static const TextStyle caption1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.normal,
    letterSpacing: 0,
  );

  /// Caption 2: 11pt regular.
  static const TextStyle caption2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.normal,
    letterSpacing: 0.07,
  );
}
