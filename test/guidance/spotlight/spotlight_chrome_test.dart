// New. komiro's three controls were a bare `GestureDetector` around an `Icon`
// and a bare `Text`: nothing a screen reader could name, and nothing with a
// suite of its own. Both are fixed here.
import 'package:carina/design_system.dart';
import 'package:carina/src/guidance/spotlight/spotlight_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'spotlight_test_harness.dart';

void main() {
  Future<void> pumpChrome(
    WidgetTester tester, {
    VoidCallback? onSkip,
    VoidCallback? onForward,
    VoidCallback? onBack,
    bool showBack = true,
    double arrowVerticalFraction = 0.5,
    double? skipTopOffset,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              SpotlightChrome(
                skipLabel: 'Skip',
                skipStyle: annotationStyle,
                onSkip: onSkip ?? () {},
                onForward: onForward ?? () {},
                onBack: onBack ?? () {},
                showBack: showBack,
                arrowVerticalFraction: arrowVerticalFraction,
                skipTopOffset: skipTopOffset,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('SpotlightChrome — the controls report', () {
    testWidgets('the forward affordance advances', (tester) async {
      var forward = 0;
      await pumpChrome(tester, onForward: () => forward++);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();

      expect(forward, 1);
    });

    testWidgets('the back affordance returns', (tester) async {
      var back = 0;
      await pumpChrome(tester, onBack: () => back++);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pump();

      expect(back, 1);
    });

    testWidgets('the skip control leaves the sequence', (tester) async {
      var skipped = 0;
      await pumpChrome(tester, onSkip: () => skipped++);

      await tester.tap(find.text('Skip'));
      await tester.pump();

      expect(skipped, 1);
    });
  });

  group('SpotlightChrome — a screen reader can work it', () {
    testWidgets('every control is a named button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpChrome(tester);

      for (final label in const ['Next', 'Back', 'Skip']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          containsSemantics(label: label, isButton: true),
          reason: '"$label" is not a button a reader can name',
        );
      }

      handle.dispose();
    });

    testWidgets('every control meets the minimum touch target', (tester) async {
      await pumpChrome(tester);

      for (final finder in [
        find.byIcon(Icons.chevron_right),
        find.byIcon(Icons.chevron_left),
        find.text('Skip'),
      ]) {
        final size = tester.getSize(
          find.ancestor(of: finder, matching: find.byType(SizedBox)).first,
        );
        expect(
          size.height,
          greaterThanOrEqualTo(CarinaSpacing.minTouchTarget),
          reason: 'a control is shorter than a finger',
        );
        expect(size.width, greaterThanOrEqualTo(CarinaSpacing.minTouchTarget));
      }
    });
  });

  group('SpotlightChrome — the back affordance on the first step', () {
    testWidgets('is in the tree, invisible and inert', (tester) async {
      var back = 0;
      await pumpChrome(tester, showBack: false, onBack: () => back++);

      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      final opacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 0);

      await tester.tap(find.byIcon(Icons.chevron_left), warnIfMissed: false);
      await tester.pump();
      expect(back, 0);
    });

    testWidgets('is not announced to a reader while it is inert', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpChrome(tester, showBack: false);

      expect(find.bySemanticsLabel('Back'), findsNothing);

      handle.dispose();
    });
  });

  group('SpotlightChrome — placement', () {
    testWidgets('the arrows sit at the fraction they were given', (
      tester,
    ) async {
      await pumpChrome(tester, arrowVerticalFraction: 0.75);

      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        tester.getTopLeft(find.byIcon(Icons.chevron_right)).dy,
        closeTo(screen.height * 0.75, 0.01),
      );
    });

    testWidgets('the skip control honours a custom top offset', (tester) async {
      await pumpChrome(tester, skipTopOffset: 120);

      expect(
        tester.getTopLeft(
          find
              .ancestor(of: find.text('Skip'), matching: find.byType(SizedBox))
              .first,
        ),
        const Offset(CarinaSpacing.lg, 120),
      );
    });
  });
}
