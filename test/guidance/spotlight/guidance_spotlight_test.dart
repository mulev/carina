// Ported from komiro@carina-donor
// test/design_system/components/onboarding/ds_onboarding_overlay_test.dart
// lines 381-3356: the overlay group, the showArrow/showSpotlight/
// customContent group, the recognizeSwipe group and the onGoBack group.
//
// Two cases do not port as written. Both named `DSSpotlightShape.bookCover`,
// an enum member carina drops: the donor's own positioning treats it exactly
// as `roundedRect` (ds_onboarding_positioning.dart:38-41) and its own test
// title said so. They run against `SpotlightShape.roundedRect` here.
import 'package:carina/design_system.dart';
import 'package:carina/guidance.dart';
import 'package:carina/src/guidance/spotlight/hand_drawn_arrow_painter.dart';
import 'package:carina/src/guidance/spotlight/spotlight_annotation.dart';
import 'package:carina/src/guidance/spotlight/spotlight_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'spotlight_test_harness.dart';

void main() {
  group('GuidanceSpotlight', () {
    testWidgets('renders the first step annotation text', (tester) async {
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps);
      expect(find.text('Step 1 text'), findsOneWidget);
    });

    testWidgets('renders skip label', (tester) async {
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps);
      expect(find.text('Skip'), findsOneWidget);
    });

    testWidgets('calls onSkip when skip label is tapped', (tester) async {
      var skipped = false;
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps, onSkip: () => skipped = true);

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(skipped, isTrue);
    });

    testWidgets('calls onComplete on last step right arrow', (tester) async {
      var completed = false;
      final steps = makeSteps(1);
      await pumpSpotlight(
        tester,
        steps: steps,
        onComplete: () => completed = true,
      );

      // Tap the right/forward arrow.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    });

    testWidgets('advances to step 2 text when right arrow tapped', (
      tester,
    ) async {
      final steps = makeSteps(2);
      await pumpMultiTargetSpotlight(tester, steps: steps);

      expect(find.text('Step 1 text'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      expect(find.text('Step 2 text'), findsOneWidget);
    });

    testWidgets('goes back to step 1 when left arrow tapped from step 2', (
      tester,
    ) async {
      final steps = makeSteps(2);
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Advance to step 2.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 text'), findsOneWidget);

      // Go back.
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 text'), findsOneWidget);
    });

    testWidgets('left arrow is hidden on first step', (tester) async {
      final steps = makeSteps(2);
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Icon is in the tree but invisible and non-interactive.
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      final opacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 0.0);
      final ignorePointer = tester.widget<IgnorePointer>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(IgnorePointer),
            )
            .first,
      );
      expect(ignorePointer.ignoring, isTrue);
    });

    testWidgets('calls onActivated when a step becomes active', (tester) async {
      var activated = false;
      final steps = makeSteps(2, onActivated: [null, () => activated = true]);
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Advance to step 2 — its onActivated fires.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(activated, isTrue);
    });

    testWidgets('calls onDeactivated when leaving a step', (tester) async {
      var deactivated = false;
      final steps = makeSteps(
        2,
        onDeactivated: [() => deactivated = true, null],
      );
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Advance past step 1 — its onDeactivated fires.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(deactivated, isTrue);
    });

    testWidgets('calls onStepChanged with correct index', (tester) async {
      int? changedTo;
      final steps = makeSteps(2);
      await pumpMultiTargetSpotlight(
        tester,
        steps: steps,
        onStepChanged: (i) => changedTo = i,
      );

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(changedTo, 1);
    });

    testWidgets('does not call onSkip when tapping outside spotlight', (
      tester,
    ) async {
      var skipped = false;
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps, onSkip: () => skipped = true);

      // Tap on the tinted area far from the spotlight target (top-left corner).
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(skipped, isFalse);
    });

    testWidgets('paints spotlight tint layer', (tester) async {
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps);

      // The overlay should contain a CustomPaint with SpotlightPainter.
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('retries positioning when target not yet laid out', (
      tester,
    ) async {
      // Step target key is NOT attached to any widget initially.
      final targetKey = GlobalKey(debugLabel: 'deferred_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Deferred step',
          arrowDirection: SpotlightArrowDirection.down,
        ),
      ];

      // Phase 1: overlay only — no widget with the target key in the tree.
      // Use pump() instead of pumpAndSettle() because the post-frame retry
      // loop won't settle while the target is missing.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: TextStyle(fontSize: 20, color: Colors.white),
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      // One frame for build + one for the post-frame callback.
      await tester.pump();
      await tester.pump();

      // The overlay should have painted at Offset.zero as a fallback.
      var painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      var spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(
        spotlightPainter.center,
        Offset.zero,
        reason: 'Initially target is missing, spotlight defaults to origin',
      );

      // Phase 2: add the target widget — simulate LibraryGrid finishing load.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: SizedBox(key: targetKey, width: 56, height: 56),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: TextStyle(fontSize: 20, color: Colors.white),
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      // Pump frames: layout the target, then the post-frame callback triggers
      // a rebuild, then verify.
      await tester.pump();
      await tester.pump();

      painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(
        spotlightPainter.center,
        isNot(Offset.zero),
        reason: 'After target appears, spotlight should move off origin',
      );
    });

    testWidgets('positions skip button at custom skipButtonTopOffset', (
      tester,
    ) async {
      final steps = makeSteps(1);
      final targetKey = steps.first.targetKey;
      const customOffset = 120.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  top: 200,
                  child: SizedBox(key: targetKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                  skipButtonTopOffset: customOffset,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the Skip text widget and verify its vertical position.
      final skipFinder = find.text('Skip');
      expect(skipFinder, findsOneWidget);
      final skipBox = tester.getTopLeft(skipFinder);
      // The skip text is vertically centered in a kToolbarHeight box
      // starting at customOffset.
      expect(skipBox.dy, closeTo(customOffset + kToolbarHeight / 2, 16.0));
    });

    testWidgets('step 0 onActivated fires on initial build', (tester) async {
      var activated = false;
      final steps = makeSteps(1, onActivated: [() => activated = true]);
      await pumpSpotlight(tester, steps: steps);

      expect(activated, isTrue);
    });

    testWidgets('calls onActivated when navigating backward to a step', (
      tester,
    ) async {
      var step0ActivatedCount = 0;
      final steps = makeSteps(
        3,
        onActivated: [() => step0ActivatedCount++, null, null],
      );
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Step 0's onActivated fires once on initial build.
      expect(step0ActivatedCount, 1);

      // Navigate forward to step 1.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      // Navigate back to step 0 — onActivated should fire again.
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(step0ActivatedCount, 2);
    });

    testWidgets(
      'calls onDeactivated for current step when navigating backward',
      (tester) async {
        var step1Deactivated = false;
        final steps = makeSteps(
          3,
          onDeactivated: [null, () => step1Deactivated = true, null],
        );
        await pumpMultiTargetSpotlight(tester, steps: steps);

        // Navigate forward to step 1.
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();

        // Navigate back to step 0 — step 1's onDeactivated should fire.
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(step1Deactivated, isTrue);
      },
    );

    testWidgets('schedules position refresh after step change', (tester) async {
      final steps = makeSteps(2);
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Record the spotlight center before navigation.
      var painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final beforePainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      final centerBefore = beforePainter.center;

      // Navigate forward (step 0 → step 1, different target).
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      // Wait for the 300ms position refresh timer.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(); // Process the scheduled rebuild.

      painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final afterPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      final centerAfter = afterPainter.center;

      // The two steps target different keys with different positions.
      expect(centerAfter, isNot(centerBefore));
    });

    testWidgets('schedules position refresh on initial build', (tester) async {
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps);

      // After pumpAndSettle, the overlay has built and the post-frame
      // callback has fired. Now wait for the 300ms position refresh.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(); // Process the rebuild.

      // Verify the spotlight is at the target, not at origin.
      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotlightPainter.center, isNot(Offset.zero));
    });

    testWidgets('left arrow hides after navigating back to first step', (
      tester,
    ) async {
      final steps = makeSteps(3);
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Advance to step 1.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      // Back arrow visible on step 1.
      final opacityBefore = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacityBefore.opacity, 1.0);

      // Go back to step 0.
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      // Back arrow hidden again.
      final opacityAfter = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacityAfter.opacity, 0.0);
    });

    testWidgets(
      'annotation text updates on backward navigation through multiple steps',
      (tester) async {
        final steps = makeSteps(4);
        await pumpMultiTargetSpotlight(tester, steps: steps);

        // Advance to step 4 (index 3).
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byIcon(Icons.chevron_right));
          await tester.pumpAndSettle();
        }
        expect(find.text('Step 4 text'), findsOneWidget);

        // Go back step by step, verify text at each.
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('Step 3 text'), findsOneWidget);
        expect(find.text('Step 4 text'), findsNothing);

        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 text'), findsOneWidget);
        expect(find.text('Step 3 text'), findsNothing);

        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('Step 1 text'), findsOneWidget);
        expect(find.text('Step 2 text'), findsNothing);
      },
    );

    testWidgets('tapping spotlight center advances to next step', (
      tester,
    ) async {
      int? changedTo;
      final steps = makeSteps(2);
      await pumpMultiTargetSpotlight(
        tester,
        steps: steps,
        onStepChanged: (i) => changedTo = i,
      );

      // Tap at the spotlight position (overlay sits above the target widget).
      final center = tester.getCenter(find.byKey(steps.first.targetKey));
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(changedTo, 1);
    });

    testWidgets('tapping spotlight on last step calls onComplete', (
      tester,
    ) async {
      var completed = false;
      final steps = makeSteps(1);
      await pumpSpotlight(
        tester,
        steps: steps,
        onComplete: () => completed = true,
      );

      // Single step: tap spotlight → should complete.
      final center = tester.getCenter(find.byKey(steps.first.targetKey));
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    });

    testWidgets('tapping outside spotlight does not advance step', (
      tester,
    ) async {
      int? changedTo;
      var completed = false;
      final steps = makeSteps(1);
      await pumpSpotlight(
        tester,
        steps: steps,
        onStepChanged: (i) => changedTo = i,
        onComplete: () => completed = true,
      );

      // Tap the tinted backdrop area, not the spotlight.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(changedTo, isNull);
      expect(completed, isFalse);
    });

    testWidgets(
      'suppresses spotlight during position settling after step change',
      (tester) async {
        // Settling only applies to roundedRect steps (targets may animate).
        final keys = List.generate(2, (_) => GlobalKey());
        final steps = [
          SpotlightStep(
            targetKey: keys[0],
            annotationText: 'Circle step',
            arrowDirection: SpotlightArrowDirection.up,
          ),
          SpotlightStep(
            targetKey: keys[1],
            annotationText: 'Rect step',
            arrowDirection: SpotlightArrowDirection.down,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(8),
            spotlightBorderRadius: 12.0,
          ),
        ];
        await pumpMultiTargetSpotlight(tester, steps: steps);

        // Advance to roundedRect step — triggers settling.
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pump(); // One frame — settling not done.

        var painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
        var spotlightPainter = painters
            .where((cp) => cp.painter is SpotlightPainter)
            .map((cp) => cp.painter as SpotlightPainter)
            .first;
        expect(
          spotlightPainter.noCutout,
          isTrue,
          reason: 'During settling, noCutout should be true',
        );

        // Wait for 300ms position refresh timer.
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(); // Process rebuild.

        painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
        spotlightPainter = painters
            .where((cp) => cp.painter is SpotlightPainter)
            .map((cp) => cp.painter as SpotlightPainter)
            .first;
        expect(
          spotlightPainter.noCutout,
          isFalse,
          reason: 'After settling, noCutout should be false',
        );
      },
    );

    testWidgets('uses rounded rect cutout for roundedRect spotlight shape', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'rect_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Rounded rect step',
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 4,
          ),
          spotlightBorderRadius: 12.0,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotlightPainter.cutoutRRect, isNotNull);
    });

    testWidgets('tappable area matches rounded rect bounds', (tester) async {
      final targetKey = GlobalKey(debugLabel: 'rect_tappable');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Tappable rect step',
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.all(8),
          spotlightBorderRadius: 12.0,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      // The target is placed at (100, 200) with size 48×48 by pumpSpotlight.
      // With padding 8, the tappable area should be (92, 192) size 64×64.
      // Find the tappable GestureDetector that advances steps — it sits
      // inside a Positioned after the backdrop GestureDetector.
      final positioned = tester.widgetList<Positioned>(find.byType(Positioned));
      // The tappable spotlight Positioned uses left/top/width/height.
      final tappable = positioned.where(
        (p) =>
            p.width != null &&
            p.height != null &&
            p.left != null &&
            p.top != null,
      );
      expect(tappable, isNotEmpty, reason: 'Should find tappable Positioned');
      final p = tappable.first;
      // Width and height should reflect target size + padding, not circle
      // diameter.
      expect(p.width, closeTo(64, 2));
      expect(p.height, closeTo(64, 2));
    });

    testWidgets('respects annotationPosition above override', (tester) async {
      final targetKey = GlobalKey(debugLabel: 'above_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Above annotation',
          arrowDirection: SpotlightArrowDirection.down,
          annotationPosition: SpotlightAnnotationPosition.above,
        ),
      ];

      // Place target near the bottom of the screen.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  bottom: 60,
                  child: SizedBox(key: targetKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Annotation should be above the target.
      final annotationTop = tester.getTopLeft(find.text('Above annotation')).dy;
      final targetTop = tester.getTopLeft(find.byKey(targetKey)).dy;
      expect(
        annotationTop,
        lessThan(targetTop),
        reason: 'Annotation should be above the spotlight target',
      );
    });

    testWidgets('roundedRect above uses padded target top edge', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'rounded_rect_above_target');
      const topPadding = 10.0;
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Rounded rect above',
          arrowDirection: SpotlightArrowDirection.down,
          annotationPosition: SpotlightAnnotationPosition.above,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.only(top: topPadding),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  top: 200,
                  child: SizedBox(key: targetKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final positioned = tester.widget<Positioned>(
        find
            .ancestor(
              of: find.byType(SpotlightAnnotation),
              matching: find.byType(Positioned),
            )
            .first,
      );
      expect(
        positioned.top,
        closeTo(200 - topPadding - 60 - CarinaSpacing.md, 1),
      );
    });

    testWidgets('respects annotationPosition below override', (tester) async {
      final targetKey = GlobalKey(debugLabel: 'below_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Below annotation',
          arrowDirection: SpotlightArrowDirection.up,
          annotationPosition: SpotlightAnnotationPosition.below,
        ),
      ];

      // Place target near the top of the screen.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  top: 60,
                  child: SizedBox(key: targetKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Annotation should be below the target.
      final annotationTop = tester.getTopLeft(find.text('Below annotation')).dy;
      final targetBottom = tester.getBottomLeft(find.byKey(targetKey)).dy;
      expect(
        annotationTop,
        greaterThan(targetBottom),
        reason: 'Annotation should be below the spotlight target',
      );
    });

    testWidgets('roundedRect below uses padded target bottom edge', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'rounded_rect_below_target');
      const bottomPadding = 12.0;
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Rounded rect below',
          arrowDirection: SpotlightArrowDirection.up,
          annotationPosition: SpotlightAnnotationPosition.below,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.only(bottom: bottomPadding),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  top: 200,
                  child: SizedBox(key: targetKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final positioned = tester.widget<Positioned>(
        find
            .ancestor(
              of: find.byType(SpotlightAnnotation),
              matching: find.byType(Positioned),
            )
            .first,
      );
      expect(
        positioned.top,
        closeTo(200 + 48 + bottomPadding + CarinaSpacing.md, 1),
      );
    });

    testWidgets('arrow painter is present in the overlay', (tester) async {
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps);

      // Find a CustomPaint whose painter type name contains 'Arrow'.
      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final hasArrowPainter = painters.any(
        (cp) =>
            cp.painter != null &&
            cp.painter.runtimeType.toString().contains('Arrow'),
      );
      expect(hasArrowPainter, isTrue);
    });

    testWidgets('renders the style it was given, underline and all', (
      tester,
    ) async {
      // komiro passed `OnboardingStyles.annotationStyle()` here — a
      // GoogleFonts face carina will not depend on. What the case is about is
      // that the caller's style reaches the text unchanged, which is the
      // regression: outside a Material, text inherits WidgetsApp's yellow
      // double-underline fallback.
      const realStyle = TextStyle(
        fontSize: 28,
        color: Colors.white,
        decoration: TextDecoration.none,
      );
      final steps = makeSteps(1);
      final targetKey = steps.first.targetKey;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  top: 200,
                  child: SizedBox(key: targetKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: realStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textWidget = tester.widget<Text>(find.text('Step 1 text'));
      expect(textWidget.style?.fontSize, 28);
      expect(textWidget.style?.decoration, TextDecoration.none);
    });

    testWidgets(
      'start annotationAlignment positions annotation on leading side',
      (tester) async {
        final key = GlobalKey(debugLabel: 'target_align');
        final steps = [
          SpotlightStep(
            targetKey: key,
            annotationText: 'Left side text',
            arrowDirection: SpotlightArrowDirection.down,
            annotationAlignment: SpotlightAnnotationAlignment.start,
          ),
        ];
        await pumpSpotlight(tester, steps: steps);

        final annotation = tester.widget<SpotlightAnnotation>(
          find.byType(SpotlightAnnotation),
        );
        expect(annotation.textAlign, TextAlign.start);

        // The Positioned parent should have a right inset > left inset,
        // pushing the annotation toward the leading side.
        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        expect(positioned.left, isNotNull);
        expect(positioned.right, isNotNull);
        expect(positioned.right!, greaterThan(positioned.left!));
      },
    );

    testWidgets(
      'end annotationAlignment positions annotation on trailing side',
      (tester) async {
        final key = GlobalKey(debugLabel: 'target_align_end');
        final steps = [
          SpotlightStep(
            targetKey: key,
            annotationText: 'Right side text',
            arrowDirection: SpotlightArrowDirection.down,
            annotationAlignment: SpotlightAnnotationAlignment.end,
          ),
        ];
        await pumpSpotlight(tester, steps: steps);

        final annotation = tester.widget<SpotlightAnnotation>(
          find.byType(SpotlightAnnotation),
        );
        expect(annotation.textAlign, TextAlign.end);

        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        expect(positioned.left, isNotNull);
        expect(positioned.right, isNotNull);
        expect(positioned.left!, greaterThan(positioned.right!));
      },
    );

    testWidgets('center annotationAlignment uses equal horizontal insets', (
      tester,
    ) async {
      final key = GlobalKey(debugLabel: 'target_align_center');
      final steps = [
        SpotlightStep(
          targetKey: key,
          annotationText: 'Center text',
          arrowDirection: SpotlightArrowDirection.down,
          annotationAlignment: SpotlightAnnotationAlignment.center,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final positioned = tester.widget<Positioned>(
        find
            .ancestor(
              of: find.byType(SpotlightAnnotation),
              matching: find.byType(Positioned),
            )
            .first,
      );
      expect(positioned.left, positioned.right);
    });

    testWidgets(
      'backward navigation works when onActivated triggers parent rebuild',
      (tester) async {
        // ignore: unused_local_variable
        var parentFlag = false;
        final keys = List.generate(3, (_) => GlobalKey());

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => Stack(
                  children: [
                    Row(
                      children: [
                        for (final key in keys)
                          SizedBox(key: key, width: 48, height: 48),
                      ],
                    ),
                    GuidanceSpotlight(
                      steps: [
                        SpotlightStep(
                          targetKey: keys[0],
                          annotationText: 'Step A',
                          arrowDirection: SpotlightArrowDirection.up,
                          onActivated: () => setState(() => parentFlag = false),
                        ),
                        SpotlightStep(
                          targetKey: keys[1],
                          annotationText: 'Step B',
                          arrowDirection: SpotlightArrowDirection.up,
                          onActivated: () => setState(() => parentFlag = true),
                        ),
                        SpotlightStep(
                          targetKey: keys[2],
                          annotationText: 'Step C',
                          arrowDirection: SpotlightArrowDirection.up,
                        ),
                      ],
                      annotationStyle: TextStyle(
                        fontSize: 20,
                        color: Colors.white,
                      ),
                      skipLabel: 'Skip',
                      onComplete: () {},
                      onSkip: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Step A'), findsOneWidget);

        // Forward to Step C.
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        expect(find.text('Step C'), findsOneWidget);

        // Back to Step B — onActivated triggers parent rebuild.
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('Step B'), findsOneWidget);
        expect(find.text('Step C'), findsNothing);

        // Back to Step A — onActivated triggers parent rebuild.
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('Step A'), findsOneWidget);
        expect(find.text('Step B'), findsNothing);

        // Back arrow hidden on first step.
        final opacity = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.byIcon(Icons.chevron_left),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(opacity.opacity, 0.0);
      },
    );

    testWidgets(
      'clamps currentStep when rebuilt with fewer steps (regression)',
      (tester) async {
        // Start with 4 steps, advance to the last one, then rebuild with
        // only 2 steps. Without the clamp this throws a RangeError.
        final keys = List.generate(4, (_) => GlobalKey());
        final longSteps = List.generate(
          4,
          (i) => SpotlightStep(
            targetKey: keys[i],
            annotationText: 'Long ${i + 1}',
            arrowDirection: SpotlightArrowDirection.up,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 200,
                    child: Row(
                      children: [
                        for (final k in keys)
                          SizedBox(key: k, width: 48, height: 48),
                      ],
                    ),
                  ),
                  GuidanceSpotlight(
                    steps: longSteps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Advance to step index 3 (last of 4).
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byIcon(Icons.chevron_right));
          await tester.pumpAndSettle();
        }
        expect(find.text('Long 4'), findsOneWidget);

        // Rebuild with only 2 steps — reuses the first 2 keys.
        final shortSteps = List.generate(
          2,
          (i) => SpotlightStep(
            targetKey: keys[i],
            annotationText: 'Short ${i + 1}',
            arrowDirection: SpotlightArrowDirection.up,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 200,
                    child: Row(
                      children: [
                        for (final k in keys.take(2))
                          SizedBox(key: k, width: 48, height: 48),
                      ],
                    ),
                  ),
                  GuidanceSpotlight(
                    steps: shortSteps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        // Must not throw RangeError.
        await tester.pumpAndSettle();

        // currentStep clamped to last available step (index 1).
        expect(find.text('Short 2'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'isLastStep true after clamp allows onComplete on forward tap',
      (tester) async {
        // After clamping to the new last step, tapping forward should complete.
        final keys = List.generate(3, (_) => GlobalKey());
        final threeSteps = List.generate(
          3,
          (i) => SpotlightStep(
            targetKey: keys[i],
            annotationText: 'A${i + 1}',
            arrowDirection: SpotlightArrowDirection.up,
          ),
        );

        var completed = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 200,
                    child: Row(
                      children: [
                        for (final k in keys)
                          SizedBox(key: k, width: 48, height: 48),
                      ],
                    ),
                  ),
                  GuidanceSpotlight(
                    steps: threeSteps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () => completed = true,
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Advance to step index 2 (last of 3).
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byIcon(Icons.chevron_right));
          await tester.pumpAndSettle();
        }

        // Rebuild with 2 steps — clamps to index 1 which is the new last.
        final twoSteps = List.generate(
          2,
          (i) => SpotlightStep(
            targetKey: keys[i],
            annotationText: 'B${i + 1}',
            arrowDirection: SpotlightArrowDirection.up,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 200,
                    child: Row(
                      children: [
                        for (final k in keys.take(2))
                          SizedBox(key: k, width: 48, height: 48),
                      ],
                    ),
                  ),
                  GuidanceSpotlight(
                    steps: twoSteps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () => completed = true,
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Now on the last step — forward tap should complete.
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        expect(completed, isTrue);
      },
    );

    testWidgets(
      'different ValueKey forces fresh state — new overlay starts at step 0',
      (tester) async {
        // Regression for the replay bug: when the same Stack position switches
        // from a phase-1 overlay (advanced to its last step) to a phase-2
        // overlay within the same frame, Flutter reuses the state if both
        // overlays share the same type and no key. The fix is to assign
        // different ValueKeys so Flutter destroys the old state and
        // creates a fresh one at step 0.
        final keys = List.generate(3, (_) => GlobalKey());

        Widget buildStack({
          required Key overlayKey,
          required List<SpotlightStep> steps,
        }) => MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  top: 200,
                  child: Row(
                    children: [
                      for (final k in keys)
                        SizedBox(key: k, width: 48, height: 48),
                    ],
                  ),
                ),
                GuidanceSpotlight(
                  key: overlayKey,
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        );

        final phase1Steps = List.generate(
          3,
          (i) => SpotlightStep(
            targetKey: keys[i],
            annotationText: 'P1 step ${i + 1}',
            arrowDirection: SpotlightArrowDirection.up,
          ),
        );

        await tester.pumpWidget(
          buildStack(overlayKey: const ValueKey('phase1'), steps: phase1Steps),
        );
        await tester.pumpAndSettle();

        // Advance phase-1 overlay to its last step (index 2).
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byIcon(Icons.chevron_right));
          await tester.pumpAndSettle();
        }
        expect(find.text('P1 step 3'), findsOneWidget);

        // Replace with phase-2 overlay using a different key.
        final phase2Steps = List.generate(
          2,
          (i) => SpotlightStep(
            targetKey: keys[i],
            annotationText: 'P2 step ${i + 1}',
            arrowDirection: SpotlightArrowDirection.up,
          ),
        );

        await tester.pumpWidget(
          buildStack(overlayKey: const ValueKey('phase2'), steps: phase2Steps),
        );
        await tester.pumpAndSettle();

        // Phase-2 overlay must start at step 0, not inherit step 2 from phase 1.
        expect(find.text('P2 step 1'), findsOneWidget);
        expect(find.text('P2 step 2'), findsNothing);
      },
    );

    // Phase 2 spotlight + side-annotation cases.

    // komiro's `DSSpotlightShape.bookCover`. Carina drops the member: the
    // donor's own positioning set `isBoundsShape` for it exactly as for
    // `roundedRect`, and the donor's own title said the cutout was the same.
    testWidgets('a custom border radius still cuts a rounded rect', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'cover_shape_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Cover step',
          arrowDirection: SpotlightArrowDirection.left,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightBorderRadius: 8.0,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotlightPainter.cutoutRRect, isNotNull);
    });

    testWidgets('right annotationPosition places annotation right of spotlight', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'right_pos_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Right side annotation',
          arrowDirection: SpotlightArrowDirection.left,
          spotlightShape: SpotlightShape.roundedRect,
          annotationPosition: SpotlightAnnotationPosition.right,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 50,
                  top: 200,
                  child: SizedBox(key: targetKey, width: 80, height: 120),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final positioned = tester.widget<Positioned>(
        find
            .ancestor(
              of: find.byType(SpotlightAnnotation),
              matching: find.byType(Positioned),
            )
            .first,
      );
      // Annotation left edge must be past the spotlight's right edge (50+80=130).
      expect(positioned.left, isNotNull);
      expect(positioned.left!, greaterThan(130));
    });

    testWidgets('left annotationPosition places annotation left of spotlight', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'left_pos_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Left side annotation',
          arrowDirection: SpotlightArrowDirection.right,
          spotlightShape: SpotlightShape.roundedRect,
          annotationPosition: SpotlightAnnotationPosition.left,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 300,
                  top: 200,
                  child: SizedBox(key: targetKey, width: 80, height: 120),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final positioned = tester.widget<Positioned>(
        find
            .ancestor(
              of: find.byType(SpotlightAnnotation),
              matching: find.byType(Positioned),
            )
            .first,
      );
      // Annotation right edge (screenWidth - right inset) must be left of
      // the spotlight's left edge (300).
      expect(positioned.right, isNotNull);
      expect(screenWidth - positioned.right!, lessThan(300));
    });

    testWidgets(
      'right annotationPosition vertically centers annotation on spotlight',
      (tester) async {
        final targetKey = GlobalKey(debugLabel: 'right_vcenter_target');
        // Target centered at dy = 300 (top=270, height=60).
        final steps = [
          SpotlightStep(
            targetKey: targetKey,
            annotationText: 'Vertically centered annotation',
            arrowDirection: SpotlightArrowDirection.left,
            spotlightShape: SpotlightShape.roundedRect,
            annotationPosition: SpotlightAnnotationPosition.right,
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 50,
                    top: 270,
                    child: SizedBox(key: targetKey, width: 80, height: 60),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        // center.dy = 270 + 30 = 300; annotationTop = 300 - 30 = 270.
        expect(positioned.top, closeTo(270, 4));
      },
    );

    testWidgets(
      'left arrowDirection targets horizontal right edge of spotlight',
      (tester) async {
        final targetKey = GlobalKey(debugLabel: 'left_arrow_horiz_target');
        final steps = [
          SpotlightStep(
            targetKey: targetKey,
            annotationText: 'Horizontal arrow step',
            arrowDirection: SpotlightArrowDirection.left,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightBorderRadius: 8.0,
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 200,
                    child: SizedBox(key: targetKey, width: 48, height: 48),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final painters = tester.widgetList<CustomPaint>(
          find.byType(CustomPaint),
        );
        final arrowPainter = painters
            .where((cp) => cp.painter is HandDrawnArrowPainter)
            .map((cp) => cp.painter as HandDrawnArrowPainter)
            .first;
        // center.dy = 200 + 24 = 224; arrowEnd must be at spotlight's vertical
        // center, not at the vertical bottom edge.
        expect(arrowPainter.end.dy, closeTo(224, 8));
      },
    );

    testWidgets('leading arrowAnchor uses annotation leading edge', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'leading_arrow_anchor');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Leading anchor',
          arrowDirection: SpotlightArrowDirection.down,
          annotationPosition: SpotlightAnnotationPosition.below,
          arrowAnchor: SpotlightArrowAnchor.leading,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final arrowPainter = painters
          .where((cp) => cp.painter is HandDrawnArrowPainter)
          .map((cp) => cp.painter as HandDrawnArrowPainter)
          .first;
      expect(
        arrowPainter.start.dx,
        closeTo(CarinaSpacing.lg + CarinaSpacing.md, 1),
      );
    });

    testWidgets('trailing arrowAnchor uses annotation trailing edge', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'trailing_arrow_anchor');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Trailing anchor',
          arrowDirection: SpotlightArrowDirection.down,
          annotationPosition: SpotlightAnnotationPosition.below,
          arrowAnchor: SpotlightArrowAnchor.trailing,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final arrowPainter = painters
          .where((cp) => cp.painter is HandDrawnArrowPainter)
          .map((cp) => cp.painter as HandDrawnArrowPainter)
          .first;
      expect(
        arrowPainter.start.dx,
        closeTo(screenWidth - CarinaSpacing.lg - CarinaSpacing.md, 1),
      );
    });

    testWidgets(
      'arrowAboveAnnotation places arrow start above annotation for right position',
      (tester) async {
        final targetKey = GlobalKey(debugLabel: 'above_arrow');
        final steps = [
          SpotlightStep(
            targetKey: targetKey,
            annotationText: 'Arrow above',
            arrowDirection: SpotlightArrowDirection.left,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightBorderRadius: 12.0,
            annotationPosition: SpotlightAnnotationPosition.right,
            arrowAboveAnnotation: true,
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 50,
                    top: 200,
                    child: SizedBox(key: targetKey, width: 120, height: 180),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final painters = tester.widgetList<CustomPaint>(
          find.byType(CustomPaint),
        );
        final arrowPainter = painters
            .where((cp) => cp.painter is HandDrawnArrowPainter)
            .map((cp) => cp.painter as HandDrawnArrowPainter)
            .first;

        // The annotation's top (annotationTop) is at roughly
        // center.dy - 30 = 260. With arrowAboveAnnotation the arrow start Y
        // should be annotationTop - spacing (above the annotation), which is
        // less than annotationTop.
        final annotationWidgets = find.text('Arrow above');
        expect(annotationWidgets, findsOneWidget);
        final annotationBox = tester.getTopLeft(annotationWidgets).dy;
        expect(
          arrowPainter.start.dy,
          lessThan(annotationBox),
          reason: 'arrow start should be above annotation text',
        );
      },
    );

    testWidgets('dual spotlight — painter receives extraCutouts', (
      tester,
    ) async {
      final primaryKey = GlobalKey(debugLabel: 'primary');
      final secondaryKey = GlobalKey(debugLabel: 'secondary');
      final steps = [
        SpotlightStep(
          targetKey: primaryKey,
          annotationText: 'Dual spotlight step',
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.all(6),
          spotlightBorderRadius: 12.0,
          secondaryTargetKey: secondaryKey,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 50,
                  top: 200,
                  child: SizedBox(key: primaryKey, width: 48, height: 48),
                ),
                Positioned(
                  left: 200,
                  top: 200,
                  child: SizedBox(key: secondaryKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotlightPainter.extraCutouts, isNotNull);
      expect(spotlightPainter.extraCutouts!.length, 1);
    });

    testWidgets('no extra cutout when secondaryTargetKey is null', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'solo_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Solo step',
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.all(6),
          spotlightBorderRadius: 12.0,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotlightPainter.extraCutouts, anyOf(isNull, isEmpty));
    });

    testWidgets('secondary spotlight is tappable — advances step', (
      tester,
    ) async {
      int? changedTo;
      final primaryKey = GlobalKey(debugLabel: 'tap_primary');
      final secondaryKey = GlobalKey(debugLabel: 'tap_secondary');
      final steps = [
        SpotlightStep(
          targetKey: primaryKey,
          annotationText: 'Step with secondary',
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.all(6),
          spotlightBorderRadius: 12.0,
          secondaryTargetKey: secondaryKey,
        ),
        SpotlightStep(
          targetKey: primaryKey,
          annotationText: 'Next step',
          arrowDirection: SpotlightArrowDirection.down,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 50,
                  top: 200,
                  child: SizedBox(key: primaryKey, width: 48, height: 48),
                ),
                Positioned(
                  left: 200,
                  top: 200,
                  child: SizedBox(key: secondaryKey, width: 48, height: 48),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                  onStepChanged: (i) => changedTo = i,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the secondary target area center.
      final secondaryCenter = tester.getCenter(find.byKey(secondaryKey));
      await tester.tapAt(secondaryCenter);
      await tester.pumpAndSettle();
      expect(changedTo, 1);
    });

    testWidgets('secondary bounds null when key has no context', (
      tester,
    ) async {
      final primaryKey = GlobalKey(debugLabel: 'ctx_primary');
      final orphanKey = GlobalKey(debugLabel: 'orphan_secondary');
      final steps = [
        SpotlightStep(
          targetKey: primaryKey,
          annotationText: 'Orphan secondary step',
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.all(6),
          spotlightBorderRadius: 12.0,
          secondaryTargetKey: orphanKey,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotlightPainter.extraCutouts, anyOf(isNull, isEmpty));
    });

    testWidgets('regression — single-spotlight steps unaffected by secondary', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'regression_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'Regression step',
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.all(6),
          spotlightBorderRadius: 12.0,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotlightPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotlightPainter.cutoutRRect, isNotNull);
      expect(spotlightPainter.extraCutouts, anyOf(isNull, isEmpty));
    });

    testWidgets(
      'right annotationPosition with secondary target anchors horizontally off secondary',
      (tester) async {
        final primaryKey = GlobalKey(debugLabel: 'sec_h_primary');
        final secondaryKey = GlobalKey(debugLabel: 'sec_h_secondary');
        final steps = [
          SpotlightStep(
            targetKey: primaryKey,
            annotationText: 'Anchored off secondary',
            arrowDirection: SpotlightArrowDirection.down,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightBorderRadius: 12.0,
            annotationPosition: SpotlightAnnotationPosition.right,
            secondaryTargetKey: secondaryKey,
          ),
        ];
        // Primary at x=200 (wide target), secondary at x=50 (narrower).
        // Without secondary anchoring, annotation left would be past 200+80+6=286.
        // With secondary anchoring, annotation left should be past 50+80+6=136.
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 200,
                    top: 300,
                    child: SizedBox(key: primaryKey, width: 80, height: 48),
                  ),
                  Positioned(
                    left: 50,
                    top: 150,
                    child: SizedBox(key: secondaryKey, width: 80, height: 120),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        // Annotation left edge should be anchored off secondary (50+80+6=136),
        // not the primary (200+80+6=286).
        expect(positioned.left, isNotNull);
        expect(positioned.left!, lessThan(200));
        expect(positioned.left!, greaterThan(130));
      },
    );

    testWidgets(
      'right annotationPosition with secondary target anchors vertically off secondary',
      (tester) async {
        final primaryKey = GlobalKey(debugLabel: 'sec_v_primary');
        final secondaryKey = GlobalKey(debugLabel: 'sec_v_secondary');
        final steps = [
          SpotlightStep(
            targetKey: primaryKey,
            annotationText: 'Vertically anchored off secondary',
            arrowDirection: SpotlightArrowDirection.down,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightBorderRadius: 12.0,
            annotationPosition: SpotlightAnnotationPosition.right,
            secondaryTargetKey: secondaryKey,
          ),
        ];
        // Primary center.dy = 400+24 = 424. Secondary center.dy = 150+60 = 210.
        // Annotation top should be near secondary center (210), not primary (424).
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 200,
                    top: 400,
                    child: SizedBox(key: primaryKey, width: 80, height: 48),
                  ),
                  Positioned(
                    left: 50,
                    top: 150,
                    child: SizedBox(key: secondaryKey, width: 80, height: 120),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        // Annotation top should be near secondary center.dy (210) minus half
        // annotation height (30) = ~180, not near 394 (primary-based).
        expect(positioned.top, isNotNull);
        expect(positioned.top!, lessThan(250));
        expect(positioned.top!, greaterThan(150));
      },
    );

    testWidgets(
      'left annotationPosition with secondary target anchors off secondary',
      (tester) async {
        final primaryKey = GlobalKey(debugLabel: 'sec_left_primary');
        final secondaryKey = GlobalKey(debugLabel: 'sec_left_secondary');
        final steps = [
          SpotlightStep(
            targetKey: primaryKey,
            annotationText: 'Left anchored off secondary',
            arrowDirection: SpotlightArrowDirection.right,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightBorderRadius: 12.0,
            annotationPosition: SpotlightAnnotationPosition.left,
            secondaryTargetKey: secondaryKey,
          ),
        ];
        // Primary at x=100 (narrow). Secondary at x=400 (further right).
        // Without secondary, annotation right inset uses primary left (100).
        // With secondary, uses secondary left (400), giving more space.
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 300,
                    child: SizedBox(key: primaryKey, width: 80, height: 48),
                  ),
                  Positioned(
                    left: 400,
                    top: 150,
                    child: SizedBox(key: secondaryKey, width: 80, height: 120),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        // For left position, the right inset = screenWidth - spotlightLeft + xl.
        // With secondary (left=400, padded left=394), right inset is large,
        // meaning annotation is squeezed to the left — which is correct for
        // left-side placement. The right inset should be based on secondary.
        expect(positioned.right, isNotNull);
        // Secondary-based: right = 800 - 394 + xl ≈ 430.
        // Primary-based would be: right = 800 - 94 + xl ≈ 730 (much larger).
        expect(positioned.right!, greaterThan(380));
      },
    );

    testWidgets(
      'right annotationPosition without secondary falls back to primary',
      (tester) async {
        final targetKey = GlobalKey(debugLabel: 'no_sec_fallback');
        final steps = [
          SpotlightStep(
            targetKey: targetKey,
            annotationText: 'No secondary fallback',
            arrowDirection: SpotlightArrowDirection.left,
            spotlightShape: SpotlightShape.roundedRect,
            annotationPosition: SpotlightAnnotationPosition.right,
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 50,
                    top: 200,
                    child: SizedBox(key: targetKey, width: 80, height: 120),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        // Without secondary, annotation left is past the primary's right edge
        // (50+80=130).
        expect(positioned.left, isNotNull);
        expect(positioned.left!, greaterThan(130));
      },
    );

    testWidgets('navigation arrows positioned in lower portion of screen', (
      tester,
    ) async {
      final steps = makeSteps(2);
      await pumpMultiTargetSpotlight(tester, steps: steps);

      final screenHeight =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final expectedTop = screenHeight * 0.5;

      // Find the chevron icons and their Positioned ancestors.
      final leftChevron = find.byIcon(Icons.chevron_left);
      final rightChevron = find.byIcon(Icons.chevron_right);
      expect(leftChevron, findsOneWidget);
      expect(rightChevron, findsOneWidget);

      final leftPositioned = tester.widget<Positioned>(
        find.ancestor(of: leftChevron, matching: find.byType(Positioned)).first,
      );
      final rightPositioned = tester.widget<Positioned>(
        find
            .ancestor(of: rightChevron, matching: find.byType(Positioned))
            .first,
      );

      expect(leftPositioned.top, closeTo(expectedTop, 1));
      expect(rightPositioned.top, closeTo(expectedTop, 1));
      // Arrows should NOT have bottom constraint (not vertically centered).
      expect(leftPositioned.bottom, isNull);
      expect(rightPositioned.bottom, isNull);
    });

    testWidgets(
      'down arrowDirection with right annotationPosition points arrow downward',
      (tester) async {
        final primaryKey = GlobalKey(debugLabel: 'down_right_primary');
        final secondaryKey = GlobalKey(debugLabel: 'down_right_secondary');
        final steps = [
          SpotlightStep(
            targetKey: primaryKey,
            annotationText: 'Arrow points down',
            arrowDirection: SpotlightArrowDirection.down,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightBorderRadius: 12.0,
            annotationPosition: SpotlightAnnotationPosition.right,
            arrowFlipCurve: true,
            secondaryTargetKey: secondaryKey,
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 50,
                    top: 400,
                    child: SizedBox(key: primaryKey, width: 200, height: 48),
                  ),
                  Positioned(
                    left: 50,
                    top: 100,
                    child: SizedBox(key: secondaryKey, width: 120, height: 180),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final painters = tester.widgetList<CustomPaint>(
          find.byType(CustomPaint),
        );
        final arrowPainter = painters
            .where((cp) => cp.painter is HandDrawnArrowPainter)
            .map((cp) => cp.painter as HandDrawnArrowPainter)
            .first;

        // Arrow start (near annotation) should be above arrow end (near
        // primary target at y=400). With down direction, endAtBottom=false,
        // so arrowEnd is at paddedRect.top.
        expect(
          arrowPainter.start.dy,
          lessThan(arrowPainter.end.dy),
          reason: 'arrow should travel downward from annotation to target',
        );
        // Arrow end should be near primary target top (400 - padding area).
        expect(arrowPainter.end.dy, closeTo(394, 12));
      },
    );

    testWidgets(
      'annotationVerticalShift applies on top of secondary target center',
      (tester) async {
        final primaryKey = GlobalKey(debugLabel: 'shift_primary');
        final secondaryKey = GlobalKey(debugLabel: 'shift_secondary');
        const shift = -40.0;
        final steps = [
          SpotlightStep(
            targetKey: primaryKey,
            annotationText: 'Shifted annotation',
            arrowDirection: SpotlightArrowDirection.down,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            spotlightBorderRadius: 12.0,
            annotationPosition: SpotlightAnnotationPosition.right,
            annotationVerticalShift: shift,
            secondaryTargetKey: secondaryKey,
          ),
        ];
        // Secondary center.dy = 150 + 60 = 210.
        // Without shift: top = 210 - 30 = 180.
        // With shift (-40): top = 180 - 40 = 140.
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 200,
                    top: 400,
                    child: SizedBox(key: primaryKey, width: 80, height: 48),
                  ),
                  Positioned(
                    left: 50,
                    top: 150,
                    child: SizedBox(key: secondaryKey, width: 80, height: 120),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final positioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        // Expected: secondary center (210) - half annotation height (30) + shift (-40) = 140.
        expect(positioned.top, isNotNull);
        expect(positioned.top!, closeTo(140, 5));
      },
    );

    testWidgets(
      'genre filter step combination: roundedRect + right + secondary + arrowAbove + flipCurve + up',
      (tester) async {
        // Mirrors the exact param combination used by the genre filter
        // onboarding step in home_screen.dart. Primary target is the genre
        // chip (top-center), secondary is the book cover (left side).
        final primaryKey = GlobalKey(debugLabel: 'genre_chip');
        final secondaryKey = GlobalKey(debugLabel: 'book_cover');
        final steps = [
          SpotlightStep(
            targetKey: primaryKey,
            secondaryTargetKey: secondaryKey,
            annotationText: 'Filter by genre',
            arrowDirection: SpotlightArrowDirection.up,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightBorderRadius: 12.0,
            annotationPosition: SpotlightAnnotationPosition.right,
            arrowFlipCurve: true,
            arrowAboveAnnotation: true,
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  // Genre chip at top-center
                  Positioned(
                    left: 200,
                    top: 100,
                    child: SizedBox(key: primaryKey, width: 80, height: 36),
                  ),
                  // Book cover at left side, below
                  Positioned(
                    left: 20,
                    top: 180,
                    child: SizedBox(key: secondaryKey, width: 120, height: 200),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Annotation should be anchored to the secondary target (book cover)
        // horizontally, not the primary (genre chip).
        final annotationPositioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(SpotlightAnnotation),
                matching: find.byType(Positioned),
              )
              .first,
        );
        // Secondary right edge = 20 + 120 = 140. Annotation left should be
        // past secondary right (140 + spacing), not past primary right (280).
        expect(annotationPositioned.left, isNotNull);
        expect(annotationPositioned.left!, lessThan(200));
        expect(annotationPositioned.left!, greaterThan(140));

        // Arrow painter exists and arrow starts above annotation.
        final painters = tester.widgetList<CustomPaint>(
          find.byType(CustomPaint),
        );
        final arrowPainter = painters
            .where((cp) => cp.painter is HandDrawnArrowPainter)
            .map((cp) => cp.painter as HandDrawnArrowPainter)
            .first;
        // Arrow should start above annotation (arrowAboveAnnotation: true)
        // and end near the genre chip (primary target).
        final annotationText = find.text('Filter by genre');
        expect(annotationText, findsOneWidget);
        final annotationTopY = tester.getTopLeft(annotationText).dy;
        expect(
          arrowPainter.start.dy,
          lessThan(annotationTopY),
          reason: 'arrow start should be above annotation text',
        );
        // Arrow end should be near the primary target (genre chip at y=100).
        expect(
          arrowPainter.end.dy,
          closeTo(136, 10),
          reason: 'arrow end should be near genre chip bottom edge',
        );
        // FlipCurve should be passed through.
        expect(arrowPainter.flipCurve, isTrue);
      },
    );

    testWidgets(
      'roundedRect spotlight with zero padding matches widget bounds exactly',
      (tester) async {
        // When spotlightPadding is omitted (EdgeInsets.zero default), the
        // spotlight cutout matches the target widget bounds — no extra padding.
        // Used by the genre filter step to match the genre chip shape.
        final targetKey = GlobalKey(debugLabel: 'zero_pad');
        final steps = [
          SpotlightStep(
            targetKey: targetKey,
            annotationText: 'No padding',
            arrowDirection: SpotlightArrowDirection.up,
            spotlightShape: SpotlightShape.roundedRect,
            spotlightBorderRadius: 12.0,
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 150,
                    child: SizedBox(key: targetKey, width: 80, height: 36),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final painters = tester.widgetList<CustomPaint>(
          find.byType(CustomPaint),
        );
        final spotPainter = painters
            .where((cp) => cp.painter is SpotlightPainter)
            .map((cp) => cp.painter as SpotlightPainter)
            .first;
        // With zero padding, cutoutRRect should match the widget bounds.
        expect(spotPainter.cutoutRRect, isNotNull);
        expect(spotPainter.cutoutRRect!.left, closeTo(100, 1));
        expect(spotPainter.cutoutRRect!.top, closeTo(150, 1));
        expect(spotPainter.cutoutRRect!.width, closeTo(80, 1));
        expect(spotPainter.cutoutRRect!.height, closeTo(36, 1));
      },
    );
  });

  group('SpotlightStep — showArrow / showSpotlight / customContent', () {
    testWidgets('arrow is not rendered when showArrow is false', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'no_arrow_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'No arrow step',
          arrowDirection: SpotlightArrowDirection.down,
          showArrow: false,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      // HandDrawnArrowPainter should not be in the tree.
      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final arrowPainters = painters.where(
        (cp) => cp.painter is HandDrawnArrowPainter,
      );
      expect(arrowPainters, isEmpty);
    });

    testWidgets('spotlight has no cutout when showSpotlight is false', (
      tester,
    ) async {
      final targetKey = GlobalKey(debugLabel: 'no_spotlight_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'No spotlight step',
          arrowDirection: SpotlightArrowDirection.down,
          showSpotlight: false,
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final spotPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotPainter.noCutout, isTrue);
    });

    testWidgets('tapping backdrop advances step when showSpotlight is false', (
      tester,
    ) async {
      final keys = List.generate(2, (_) => GlobalKey());
      final steps = [
        SpotlightStep(
          targetKey: keys[0],
          annotationText: 'No spotlight',
          arrowDirection: SpotlightArrowDirection.down,
          showSpotlight: false,
        ),
        SpotlightStep(
          targetKey: keys[1],
          annotationText: 'Step 2',
          arrowDirection: SpotlightArrowDirection.up,
        ),
      ];
      await pumpMultiTargetSpotlight(tester, steps: steps);

      expect(find.text('No spotlight'), findsOneWidget);

      // Tap the backdrop area (top-left corner, away from any spotlight).
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Step 2'), findsOneWidget);
    });

    testWidgets('customContent is rendered when provided', (tester) async {
      final targetKey = GlobalKey(debugLabel: 'custom_content_target');
      final steps = [
        SpotlightStep(
          targetKey: targetKey,
          annotationText: 'With custom content',
          arrowDirection: SpotlightArrowDirection.down,
          customContent: const Icon(Icons.star),
        ),
      ];
      await pumpSpotlight(tester, steps: steps);

      expect(find.byIcon(Icons.star), findsOneWidget);
    });

    testWidgets('customContent is not rendered when null (default)', (
      tester,
    ) async {
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps);

      // Icon.star should not be in the tree with default steps.
      expect(find.byIcon(Icons.star), findsNothing);
    });

    testWidgets('other steps still show arrow and spotlight', (tester) async {
      final keys = List.generate(2, (_) => GlobalKey());
      final steps = [
        SpotlightStep(
          targetKey: keys[0],
          annotationText: 'Custom step',
          arrowDirection: SpotlightArrowDirection.down,
          showArrow: false,
          showSpotlight: false,
          customContent: const Icon(Icons.star),
        ),
        SpotlightStep(
          targetKey: keys[1],
          annotationText: 'Normal step',
          arrowDirection: SpotlightArrowDirection.up,
        ),
      ];
      await pumpMultiTargetSpotlight(tester, steps: steps);

      // Advance to step 2.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      // Arrow should be rendered for normal step.
      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      final arrowPainters = painters.where(
        (cp) => cp.painter is HandDrawnArrowPainter,
      );
      expect(arrowPainters, isNotEmpty);

      // Spotlight should have a cutout (noCutout = false).
      final spotPainter = painters
          .where((cp) => cp.painter is SpotlightPainter)
          .map((cp) => cp.painter as SpotlightPainter)
          .first;
      expect(spotPainter.noCutout, isFalse);

      // Custom content icon should no longer be visible.
      expect(find.byIcon(Icons.star), findsNothing);
    });

    testWidgets(
      'annotation wrapped in IgnorePointer — tap passes to backdrop',
      (tester) async {
        final key1 = GlobalKey(debugLabel: 'ann_target_1');
        final key2 = GlobalKey(debugLabel: 'ann_target_2');
        var stepIndex = 0;
        final steps = [
          SpotlightStep(
            targetKey: key1,
            annotationText: 'Tap through me',
            arrowDirection: SpotlightArrowDirection.down,
            showSpotlight: false,
          ),
          SpotlightStep(
            targetKey: key2,
            annotationText: 'Next',
            arrowDirection: SpotlightArrowDirection.down,
          ),
        ];

        await pumpMultiTargetSpotlight(
          tester,
          steps: steps,
          onStepChanged: (i) => stepIndex = i,
        );

        // Find the annotation text and tap it directly.
        final annotationFinder = find.text('Tap through me');
        expect(annotationFinder, findsOneWidget);
        await tester.tap(annotationFinder);
        await tester.pumpAndSettle();

        // Tap should pass through IgnorePointer to the backdrop's onTap,
        // which calls _goForward when showSpotlight is false.
        expect(stepIndex, 1);
      },
    );
  });

  group('SpotlightStep — recognizeSwipe', () {
    testWidgets('swipe left advances to next step', (tester) async {
      final key1 = GlobalKey(debugLabel: 'swipe_1');
      final key2 = GlobalKey(debugLabel: 'swipe_2');
      var stepIndex = 0;
      final steps = [
        SpotlightStep(
          targetKey: key1,
          annotationText: 'Swipe step',
          arrowDirection: SpotlightArrowDirection.down,
          showSpotlight: false,
          recognizeSwipe: true,
        ),
        SpotlightStep(
          targetKey: key2,
          annotationText: 'Next step',
          arrowDirection: SpotlightArrowDirection.down,
        ),
      ];

      await pumpMultiTargetSpotlight(
        tester,
        steps: steps,
        onStepChanged: (i) => stepIndex = i,
      );

      // Swipe left (negative velocity) should advance.
      await tester.fling(
        find.byType(GuidanceSpotlight),
        const Offset(-200, 0),
        500,
      );
      await tester.pumpAndSettle();

      expect(stepIndex, 1);
    });

    testWidgets('swipe right goes back to previous step', (tester) async {
      final key1 = GlobalKey(debugLabel: 'swipe_1');
      final key2 = GlobalKey(debugLabel: 'swipe_2');
      final key3 = GlobalKey(debugLabel: 'swipe_3');
      var stepIndex = 0;
      final steps = [
        SpotlightStep(
          targetKey: key1,
          annotationText: 'Swipe step 1',
          arrowDirection: SpotlightArrowDirection.down,
          showSpotlight: false,
          recognizeSwipe: true,
        ),
        SpotlightStep(
          targetKey: key2,
          annotationText: 'Swipe step 2',
          arrowDirection: SpotlightArrowDirection.down,
          showSpotlight: false,
          recognizeSwipe: true,
        ),
        SpotlightStep(
          targetKey: key3,
          annotationText: 'Step 3',
          arrowDirection: SpotlightArrowDirection.down,
        ),
      ];

      await pumpMultiTargetSpotlight(
        tester,
        steps: steps,
        onStepChanged: (i) => stepIndex = i,
      );

      final finder = find.byType(GuidanceSpotlight);

      // Swipe left to advance to step 1.
      await tester.fling(finder, const Offset(-200, 0), 500);
      await tester.pumpAndSettle();
      expect(stepIndex, 1);

      // Swipe right should go back to step 0.
      await tester.fling(finder, const Offset(200, 0), 500);
      await tester.pumpAndSettle();
      expect(stepIndex, 0);
    });

    testWidgets('swipe is ignored when recognizeSwipe is false', (
      tester,
    ) async {
      final key1 = GlobalKey(debugLabel: 'no_swipe_1');
      final key2 = GlobalKey(debugLabel: 'no_swipe_2');
      var stepIndex = 0;
      final steps = [
        SpotlightStep(
          targetKey: key1,
          annotationText: 'No swipe step',
          arrowDirection: SpotlightArrowDirection.down,
          showSpotlight: false,
        ),
        SpotlightStep(
          targetKey: key2,
          annotationText: 'Next step',
          arrowDirection: SpotlightArrowDirection.down,
        ),
      ];

      await pumpMultiTargetSpotlight(
        tester,
        steps: steps,
        onStepChanged: (i) => stepIndex = i,
      );

      // Swipe left should NOT advance because recognizeSwipe is false.
      await tester.fling(
        find.byType(GuidanceSpotlight),
        const Offset(-200, 0),
        500,
      );
      await tester.pumpAndSettle();

      expect(stepIndex, 0);
    });

    testWidgets('swipe right on first step with no onGoBack is ignored', (
      tester,
    ) async {
      final key1 = GlobalKey(debugLabel: 'blocked_back_1');
      final key2 = GlobalKey(debugLabel: 'blocked_back_2');
      int? stepIndex;
      final steps = [
        SpotlightStep(
          targetKey: key1,
          annotationText: 'Swipe step',
          arrowDirection: SpotlightArrowDirection.down,
          showSpotlight: false,
          recognizeSwipe: true,
        ),
        SpotlightStep(
          targetKey: key2,
          annotationText: 'Next step',
          arrowDirection: SpotlightArrowDirection.down,
        ),
      ];

      await pumpMultiTargetSpotlight(
        tester,
        steps: steps,
        onStepChanged: (i) => stepIndex = i,
      );

      await tester.fling(
        find.byType(GuidanceSpotlight),
        const Offset(200, 0),
        500,
      );
      await tester.pumpAndSettle();

      expect(stepIndex, isNull);
      expect(find.text('Swipe step'), findsOneWidget);
      expect(find.text('Next step'), findsNothing);
    });
  });

  group('onGoBack', () {
    testWidgets(
      'back arrow is visible on first step when onGoBack is provided',
      (tester) async {
        final steps = makeSteps(1);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 200,
                    child: SizedBox(
                      key: steps.first.targetKey,
                      width: 48,
                      height: 48,
                    ),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                    onGoBack: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final opacity = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.byIcon(Icons.chevron_left),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(opacity.opacity, 1.0);

        final ignorePointer = tester.widget<IgnorePointer>(
          find
              .ancestor(
                of: find.byIcon(Icons.chevron_left),
                matching: find.byType(IgnorePointer),
              )
              .first,
        );
        expect(ignorePointer.ignoring, isFalse);
      },
    );

    testWidgets('back arrow is hidden on first step when onGoBack is null', (
      tester,
    ) async {
      final steps = makeSteps(1);
      await pumpSpotlight(tester, steps: steps);

      final opacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 0.0);

      final ignorePointer = tester.widget<IgnorePointer>(
        find
            .ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(IgnorePointer),
            )
            .first,
      );
      expect(ignorePointer.ignoring, isTrue);
    });

    testWidgets('tapping back arrow on first step calls onGoBack', (
      tester,
    ) async {
      var called = false;
      final steps = makeSteps(1);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 100,
                  top: 200,
                  child: SizedBox(
                    key: steps.first.targetKey,
                    width: 48,
                    height: 48,
                  ),
                ),
                GuidanceSpotlight(
                  steps: steps,
                  annotationStyle: annotationStyle,
                  skipLabel: 'Skip',
                  onComplete: () {},
                  onSkip: () {},
                  onGoBack: () => called = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      expect(called, isTrue);
    });

    testWidgets(
      'back arrow on non-first step navigates normally instead of calling onGoBack',
      (tester) async {
        var goBackCalled = false;
        final steps = makeSteps(2);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 200,
                    child: Row(
                      children: [
                        for (final step in steps)
                          SizedBox(key: step.targetKey, width: 48, height: 48),
                      ],
                    ),
                  ),
                  GuidanceSpotlight(
                    steps: steps,
                    annotationStyle: annotationStyle,
                    skipLabel: 'Skip',
                    onComplete: () {},
                    onSkip: () {},
                    onGoBack: () => goBackCalled = true,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Advance to step 2
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 text'), findsOneWidget);

        // Go back — should navigate to step 1, not call onGoBack
        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('Step 1 text'), findsOneWidget);
        expect(goBackCalled, isFalse);
      },
    );
  });
}
