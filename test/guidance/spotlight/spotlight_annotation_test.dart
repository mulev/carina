// Ported from komiro@carina-donor
// test/design_system/components/onboarding/ds_onboarding_overlay_test.dart
// lines 308-379, the `DSOnboardingAnnotation` group.
//
// Two changes. The donor took an `arrowDirection` it never read — a parameter
// with no behaviour behind it, so carina does not declare it. And the donor
// announced nothing at all: the live-region case is new, and it is the same
// rule the note already keeps.
import 'package:carina/src/guidance/spotlight/spotlight_annotation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'spotlight_test_harness.dart';

void main() {
  Future<void> pumpAnnotation(
    WidgetTester tester, {
    required String text,
    TextAlign? textAlign,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SpotlightAnnotation(
          text: text,
          annotationStyle: annotationStyle,
          textAlign: textAlign ?? TextAlign.center,
        ),
      ),
    ),
  );

  group('SpotlightAnnotation', () {
    testWidgets('renders text with provided style', (tester) async {
      await pumpAnnotation(tester, text: 'Hello annotation');

      expect(find.text('Hello annotation'), findsOneWidget);
      final textWidget = tester.widget<Text>(find.text('Hello annotation'));
      expect(textWidget.style, annotationStyle);
    });

    testWidgets('uses center text alignment by default', (tester) async {
      await pumpAnnotation(tester, text: 'Centered');

      final textWidget = tester.widget<Text>(find.text('Centered'));
      expect(textWidget.textAlign, TextAlign.center);
    });

    testWidgets('uses start text alignment when specified', (tester) async {
      await pumpAnnotation(
        tester,
        text: 'Left aligned',
        textAlign: TextAlign.start,
      );

      final textWidget = tester.widget<Text>(find.text('Left aligned'));
      expect(textWidget.textAlign, TextAlign.start);
    });

    testWidgets('uses end text alignment when specified', (tester) async {
      await pumpAnnotation(
        tester,
        text: 'Right aligned',
        textAlign: TextAlign.end,
      );

      final textWidget = tester.widget<Text>(find.text('Right aligned'));
      expect(textWidget.textAlign, TextAlign.end);
    });

    testWidgets('announces the step sentence as one live region', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpAnnotation(tester, text: 'Tap here to open the contents');

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Tap here to open the contents'),
        ),
        containsSemantics(
          label: 'Tap here to open the contents',
          isLiveRegion: true,
        ),
      );

      handle.dispose();
    });
  });
}
