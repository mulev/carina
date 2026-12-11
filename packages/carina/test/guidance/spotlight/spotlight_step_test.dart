// New. komiro's `DSOnboardingStep` had no suite of its own — every default it
// declares was only ever exercised through a pumped overlay.
import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final targetKey = GlobalKey(debugLabel: 'target');

  test('a step keeps the donor defaults', () {
    final step = SpotlightStep(
      targetKey: targetKey,
      annotationText: 'Tap here',
      arrowDirection: SpotlightArrowDirection.up,
    );

    expect(step.spotlightRadius, 44);
    expect(step.spotlightShape, SpotlightShape.circle);
    expect(step.spotlightPadding, EdgeInsets.zero);
    expect(step.spotlightBorderRadius, 12);
    expect(step.annotationPosition, SpotlightAnnotationPosition.auto);
    expect(step.annotationAlignment, SpotlightAnnotationAlignment.center);
    expect(step.arrowAnchor, SpotlightArrowAnchor.center);
    expect(step.arrowFlipCurve, isFalse);
    expect(step.annotationVerticalShift, 0);
    expect(step.arrowAboveAnnotation, isFalse);
    expect(step.annotationHeight, 60);
    expect(step.showArrow, isTrue);
    expect(step.showSpotlight, isTrue);
    expect(step.customContent, isNull);
    expect(step.navArrowVerticalPosition, 0.5);
    expect(step.onActivated, isNull);
    expect(step.onDeactivated, isNull);
    expect(step.secondaryTargetKey, isNull);
    expect(step.recognizeSwipe, isFalse);
  });

  test('a step carries what it was given', () {
    final secondary = GlobalKey(debugLabel: 'secondary');
    const content = SizedBox.shrink();
    final step = SpotlightStep(
      targetKey: targetKey,
      annotationText: 'Swipe to turn',
      arrowDirection: SpotlightArrowDirection.left,
      spotlightRadius: 60,
      spotlightShape: SpotlightShape.roundedRect,
      spotlightPadding: const EdgeInsets.all(8),
      spotlightBorderRadius: 20,
      annotationPosition: SpotlightAnnotationPosition.below,
      annotationAlignment: SpotlightAnnotationAlignment.end,
      arrowAnchor: SpotlightArrowAnchor.trailing,
      arrowFlipCurve: true,
      annotationVerticalShift: -12,
      arrowAboveAnnotation: true,
      annotationHeight: 90,
      showArrow: false,
      showSpotlight: false,
      customContent: content,
      navArrowVerticalPosition: 0.8,
      secondaryTargetKey: secondary,
      recognizeSwipe: true,
    );

    expect(step.spotlightRadius, 60);
    expect(step.spotlightShape, SpotlightShape.roundedRect);
    expect(step.spotlightPadding, const EdgeInsets.all(8));
    expect(step.spotlightBorderRadius, 20);
    expect(step.annotationPosition, SpotlightAnnotationPosition.below);
    expect(step.annotationAlignment, SpotlightAnnotationAlignment.end);
    expect(step.arrowAnchor, SpotlightArrowAnchor.trailing);
    expect(step.arrowFlipCurve, isTrue);
    expect(step.annotationVerticalShift, -12);
    expect(step.arrowAboveAnnotation, isTrue);
    expect(step.annotationHeight, 90);
    expect(step.showArrow, isFalse);
    expect(step.showSpotlight, isFalse);
    expect(step.customContent, same(content));
    expect(step.navArrowVerticalPosition, 0.8);
    expect(step.secondaryTargetKey, same(secondary));
    expect(step.recognizeSwipe, isTrue);
  });

  test('every enum the step declares is reachable', () {
    expect(SpotlightArrowDirection.values, hasLength(4));
    // `bookCover` is gone: komiro's own positioning treated it exactly as
    // `roundedRect`, so it named a product noun and changed no pixel.
    expect(SpotlightShape.values, [
      SpotlightShape.circle,
      SpotlightShape.roundedRect,
    ]);
    expect(SpotlightAnnotationPosition.values, hasLength(5));
    expect(SpotlightAnnotationAlignment.values, hasLength(3));
    expect(SpotlightArrowAnchor.values, hasLength(3));
  });

  test('the step callbacks fire on the step that owns them', () {
    var activated = 0;
    var deactivated = 0;
    final step = SpotlightStep(
      targetKey: targetKey,
      annotationText: 'Tap here',
      arrowDirection: SpotlightArrowDirection.up,
      onActivated: () => activated++,
      onDeactivated: () => deactivated++,
    );

    step.onActivated!();
    step.onDeactivated!();

    expect(activated, 1);
    expect(deactivated, 1);
  });
}
