import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The family every token style declares. Pinned here rather than read off a
/// style, so a style that silently loses it fails instead of agreeing.
const _fontFamily = '.SF Pro Text';

/// One row per scale entry: the style, then its size, weight and tracking.
const _scale = <String, (TextStyle, double, FontWeight, double)>{
  'largeTitle': (CarinaTypography.largeTitle, 34, FontWeight.bold, 0.37),
  'title1': (CarinaTypography.title1, 28, FontWeight.bold, 0.36),
  'title2': (CarinaTypography.title2, 22, FontWeight.bold, 0.35),
  'title3': (CarinaTypography.title3, 20, FontWeight.w600, 0.38),
  'headline': (CarinaTypography.headline, 17, FontWeight.w600, -0.41),
  'body': (CarinaTypography.body, 17, FontWeight.normal, -0.41),
  'callout': (CarinaTypography.callout, 16, FontWeight.normal, -0.32),
  'subheadline': (CarinaTypography.subheadline, 15, FontWeight.normal, -0.24),
  'footnote': (CarinaTypography.footnote, 13, FontWeight.normal, -0.08),
  'caption1': (CarinaTypography.caption1, 12, FontWeight.normal, 0),
  'caption2': (CarinaTypography.caption2, 11, FontWeight.normal, 0.07),
};

void main() {
  group('CarinaTypography scale', () {
    for (final entry in _scale.entries) {
      test('${entry.key} carries its token size, weight and tracking', () {
        final (style, size, weight, tracking) = entry.value;

        expect(style.fontSize, size);
        expect(style.fontWeight, weight);
        expect(style.letterSpacing, tracking);
      });
    }

    test('every style declares the token font family', () {
      for (final entry in _scale.entries) {
        final (style, _, _, _) = entry.value;

        expect(style.fontFamily, _fontFamily, reason: entry.key);
      }
    });
  });

  group('CarinaTypography.fixedLineHeightOf', () {
    test('the pinned line box factor is 1.25', () {
      expect(CarinaTypography.fixedLineHeight, 1.25);
    });

    testWidgets('matches what a TextPainter reports for the pinned box', (
      tester,
    ) async {
      final painter = TextPainter(
        text: TextSpan(
          style: CarinaTypography.body.copyWith(
            height: CarinaTypography.fixedLineHeight,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      final measured = painter.preferredLineHeight;
      painter.dispose();

      expect(
        CarinaTypography.fixedLineHeightOf(
          CarinaTypography.body,
          TextScaler.noScaling,
        ),
        measured,
      );
    });

    testWidgets('grows with the text scaler', (tester) async {
      final unscaled = CarinaTypography.fixedLineHeightOf(
        CarinaTypography.body,
        TextScaler.noScaling,
      );
      final doubled = CarinaTypography.fixedLineHeightOf(
        CarinaTypography.body,
        const TextScaler.linear(2),
      );

      expect(doubled, greaterThan(unscaled));
    });

    testWidgets('returns an identical value for the same style and scaler', (
      tester,
    ) async {
      final first = CarinaTypography.fixedLineHeightOf(
        CarinaTypography.footnote,
        TextScaler.noScaling,
      );
      final second = CarinaTypography.fixedLineHeightOf(
        CarinaTypography.footnote,
        TextScaler.noScaling,
      );

      expect(second, first);
    });
  });
}
