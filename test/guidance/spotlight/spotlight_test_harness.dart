// Ported from komiro@carina-donor
// test/design_system/components/onboarding/ds_onboarding_overlay_test.dart
// lines 19-48, 52-71 and 75-113 — the three helpers its four groups shared.
// `OnboardingStyles.annotationStyle()` is replaced by the plain style the
// donor's own `annotationStyle` local already used: carina takes no font
// dependency, so the face is the app's to pass in.
import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The style every ported case passes to the spotlight.
const annotationStyle = TextStyle(fontSize: 20, color: Colors.white);

/// Pumps a [MaterialApp] with a positioned target box and a
/// [GuidanceSpotlight] on top. Returns the [GlobalKey] attached to the target
/// so tests can verify spotlight positioning.
Future<GlobalKey> pumpSpotlight(
  WidgetTester tester, {
  required List<SpotlightStep> steps,
  VoidCallback? onComplete,
  VoidCallback? onSkip,
  ValueChanged<int>? onStepChanged,
}) async {
  final targetKey = steps.first.targetKey;
  // Build a stack: target box underneath, spotlight on top.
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
              onComplete: onComplete ?? () {},
              onSkip: onSkip ?? () {},
              onStepChanged: onStepChanged,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return targetKey;
}

/// Creates a list of [SpotlightStep] with the given [count], each attached to
/// a distinct [GlobalKey].
List<SpotlightStep> makeSteps(
  int count, {
  List<VoidCallback?>? onActivated,
  List<VoidCallback?>? onDeactivated,
}) => List.generate(count, (i) {
  final key = GlobalKey(debugLabel: 'target_$i');
  return SpotlightStep(
    targetKey: key,
    annotationText: 'Step ${i + 1} text',
    arrowDirection: SpotlightArrowDirection.up,
    onActivated: onActivated != null && i < onActivated.length
        ? onActivated[i]
        : null,
    onDeactivated: onDeactivated != null && i < onDeactivated.length
        ? onDeactivated[i]
        : null,
  );
});

/// Pumps a multi-target spotlight. Each step's target is laid out in a row so
/// that every [GlobalKey] has a valid render object.
Future<void> pumpMultiTargetSpotlight(
  WidgetTester tester, {
  required List<SpotlightStep> steps,
  VoidCallback? onComplete,
  VoidCallback? onSkip,
  ValueChanged<int>? onStepChanged,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData.light(),
      home: Scaffold(
        body: Stack(
          children: [
            // Lay out each target in a row below the skip button area.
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
              onComplete: onComplete ?? () {},
              onSkip: onSkip ?? () {},
              onStepChanged: onStepChanged,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
