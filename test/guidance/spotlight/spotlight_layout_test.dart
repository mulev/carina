// New. komiro's geometry lived in an extension on the overlay's private State,
// so none of it could be exercised without pumping the whole overlay. This is
// the same arithmetic, asked directly.
import 'package:carina/guidance.dart';
import 'package:carina/src/guidance/spotlight/spotlight_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const screen = Size(400, 800);
  final targetKey = GlobalKey(debugLabel: 'target');

  // 48×48 at (100, 200) — the harness geometry, so a failure here and a
  // failure in the widget suite are about the same numbers.
  const target = Rect.fromLTWH(100, 200, 48, 48);
  const center = Offset(124, 224);

  SpotlightStep stepWith({
    SpotlightArrowDirection arrowDirection = SpotlightArrowDirection.up,
    SpotlightShape spotlightShape = SpotlightShape.circle,
    EdgeInsets spotlightPadding = EdgeInsets.zero,
    double spotlightBorderRadius = 12,
    SpotlightAnnotationPosition annotationPosition =
        SpotlightAnnotationPosition.auto,
    SpotlightAnnotationAlignment annotationAlignment =
        SpotlightAnnotationAlignment.center,
    SpotlightArrowAnchor arrowAnchor = SpotlightArrowAnchor.center,
    double annotationVerticalShift = 0,
    bool arrowAboveAnnotation = false,
    double annotationHeight = 60,
    GlobalKey? secondaryTargetKey,
  }) => SpotlightStep(
    targetKey: targetKey,
    annotationText: 'Tap here',
    arrowDirection: arrowDirection,
    spotlightShape: spotlightShape,
    spotlightPadding: spotlightPadding,
    spotlightBorderRadius: spotlightBorderRadius,
    annotationPosition: annotationPosition,
    annotationAlignment: annotationAlignment,
    arrowAnchor: arrowAnchor,
    annotationVerticalShift: annotationVerticalShift,
    arrowAboveAnnotation: arrowAboveAnnotation,
    annotationHeight: annotationHeight,
    secondaryTargetKey: secondaryTargetKey,
  );

  SpotlightMetrics metricsFor(
    SpotlightStep step, {
    Rect? targetBounds = target,
    Rect? secondaryTargetBounds,
    bool settled = true,
  }) => SpotlightLayout.of(
    step: step,
    screenSize: screen,
    targetBounds: targetBounds,
    secondaryTargetBounds: secondaryTargetBounds,
    settled: settled,
  );

  group('SpotlightLayout — the cutout', () {
    test('a circle step cuts nothing out of the tint by rect', () {
      final metrics = metricsFor(stepWith());

      expect(metrics.paddedRect, isNull);
      expect(metrics.cutoutRRect, isNull);
      expect(metrics.settling, isFalse);
    });

    test('a rounded-rect step cuts out the padded target', () {
      final metrics = metricsFor(
        stepWith(
          spotlightShape: SpotlightShape.roundedRect,
          spotlightPadding: const EdgeInsets.all(6),
          spotlightBorderRadius: 8,
        ),
      );

      expect(metrics.paddedRect, const Rect.fromLTWH(94, 194, 60, 60));
      expect(
        metrics.cutoutRRect!.outerRect,
        const Rect.fromLTWH(94, 194, 60, 60),
      );
      expect(metrics.cutoutRRect!.blRadiusX, 8);
    });

    test('an unsettled rounded-rect step cuts nothing out yet', () {
      // The target was measured during a build and may have moved since;
      // a hole in the wrong place reads as a bug, a full tint reads as a
      // moment.
      final metrics = metricsFor(
        stepWith(spotlightShape: SpotlightShape.roundedRect),
        settled: false,
      );

      expect(metrics.settling, isTrue);
      expect(metrics.cutoutRRect, isNull);
      expect(metrics.paddedRect, isNull);
    });

    test('a circle step is never settling, however fresh the measurement', () {
      final metrics = metricsFor(stepWith(), settled: false);

      expect(metrics.settling, isFalse);
    });

    test('a secondary target gets its own cutout', () {
      final metrics = metricsFor(
        stepWith(spotlightShape: SpotlightShape.roundedRect),
        secondaryTargetBounds: const Rect.fromLTWH(200, 400, 40, 40),
      );

      expect(
        metrics.secondaryPaddedRect,
        const Rect.fromLTWH(194, 394, 52, 52),
      );
      expect(metrics.secondaryCutoutRRect!.blRadiusX, 10);
    });

    test('no secondary bounds, no second hole', () {
      final metrics = metricsFor(
        stepWith(spotlightShape: SpotlightShape.roundedRect),
      );

      expect(metrics.secondaryPaddedRect, isNull);
      expect(metrics.secondaryCutoutRRect, isNull);
    });
  });

  group('SpotlightLayout — where the annotation goes', () {
    test('below the spotlight when there is room under it', () {
      // 224 + 44 + 12
      expect(metricsFor(stepWith()).annotationTop, 280);
    });

    test('above the spotlight when there is not', () {
      // 760 − 44 − 60 − 12
      final metrics = metricsFor(
        stepWith(),
        targetBounds: const Rect.fromLTWH(100, 736, 48, 48),
      );

      expect(metrics.annotationTop, 644);
    });

    test('the above override wins over the free space', () {
      // 224 − 44 − 60 − 12
      expect(
        metricsFor(
          stepWith(annotationPosition: SpotlightAnnotationPosition.above),
        ).annotationTop,
        108,
      );
    });

    test('the below override reads the padded target edge on a rect step', () {
      // 248 + 6 + 12
      expect(
        metricsFor(
          stepWith(
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            annotationPosition: SpotlightAnnotationPosition.below,
          ),
        ).annotationTop,
        266,
      );
    });

    test('the above override reads the padded target edge on a rect step', () {
      // 200 − 6 − 60 − 12
      expect(
        metricsFor(
          stepWith(
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(6),
            annotationPosition: SpotlightAnnotationPosition.above,
          ),
        ).annotationTop,
        122,
      );
    });

    test('the vertical shift moves it after the decision, not before', () {
      expect(
        metricsFor(stepWith(annotationVerticalShift: -20)).annotationTop,
        260,
      );
    });

    test('a side position centres it on the target instead', () {
      // 224 − 30
      expect(
        metricsFor(
          stepWith(annotationPosition: SpotlightAnnotationPosition.right),
        ).annotationTop,
        194,
      );
    });

    test(
      'a side position centres on the secondary target when there is one',
      () {
        // 420 − 30
        expect(
          metricsFor(
            stepWith(annotationPosition: SpotlightAnnotationPosition.left),
            secondaryTargetBounds: const Rect.fromLTWH(200, 400, 40, 40),
          ).annotationTop,
          390,
        );
      },
    );
  });

  group('SpotlightLayout — how wide the annotation is', () {
    test('centred spans the screen minus one gutter each side', () {
      final metrics = metricsFor(stepWith());

      expect(metrics.annotationLeft, 16);
      expect(metrics.annotationRight, 16);
    });

    test('leading alignment keeps it on the leading side', () {
      final metrics = metricsFor(
        stepWith(annotationAlignment: SpotlightAnnotationAlignment.start),
      );

      expect(metrics.annotationLeft, 16);
      expect(metrics.annotationRight, closeTo(220, 0.0001)); // 400 × 0.55
    });

    test('trailing alignment keeps it on the trailing side', () {
      final metrics = metricsFor(
        stepWith(annotationAlignment: SpotlightAnnotationAlignment.end),
      );

      expect(metrics.annotationLeft, closeTo(220, 0.0001));
      expect(metrics.annotationRight, 16);
    });

    test('the right position starts clear of the spotlight', () {
      // A circle step has no padded rect, so the radius is the edge:
      // 124 + 44 + 20.
      final metrics = metricsFor(
        stepWith(annotationPosition: SpotlightAnnotationPosition.right),
      );

      expect(metrics.annotationLeft, 188);
      expect(metrics.annotationRight, 16);
    });

    test('the left position ends clear of the spotlight', () {
      // 400 − (124 − 44) + 20
      final metrics = metricsFor(
        stepWith(annotationPosition: SpotlightAnnotationPosition.left),
      );

      expect(metrics.annotationLeft, 16);
      expect(metrics.annotationRight, 340);
    });

    test(
      'a side position anchors to the secondary target when there is one',
      () {
        // Secondary padded by the step's own padding: 200 − 4 = 196 on the left,
        // so the annotation ends at 400 − 196 + 20.
        final metrics = metricsFor(
          stepWith(
            spotlightShape: SpotlightShape.roundedRect,
            spotlightPadding: const EdgeInsets.all(4),
            annotationPosition: SpotlightAnnotationPosition.left,
          ),
          secondaryTargetBounds: const Rect.fromLTWH(200, 400, 40, 40),
        );

        expect(metrics.annotationRight, 224);
      },
    );
  });

  group('SpotlightLayout — where the arrow starts', () {
    test('a centred anchor leaves from the annotation middle', () {
      final metrics = metricsFor(stepWith());

      // (16 + 384) / 2, and 4pt clear of the annotation's top edge because
      // the annotation sits below the target.
      expect(metrics.arrowStart, const Offset(200, 276));
    });

    test('a leading anchor leaves from the annotation leading edge', () {
      expect(
        metricsFor(
          stepWith(arrowAnchor: SpotlightArrowAnchor.leading),
        ).arrowStart.dx,
        28, // 16 + 12
      );
    });

    test('a trailing anchor leaves from the annotation trailing edge', () {
      expect(
        metricsFor(
          stepWith(arrowAnchor: SpotlightArrowAnchor.trailing),
        ).arrowStart.dx,
        372, // 400 − 16 − 12
      );
    });

    test('an annotation above the target is left from its bottom edge', () {
      // annotationTop 644, + 60 height + 4
      final metrics = metricsFor(
        stepWith(),
        targetBounds: const Rect.fromLTWH(100, 736, 48, 48),
      );

      expect(metrics.arrowStart.dy, 708);
    });

    test('a side position leaves from under the annotation box', () {
      // annotationTop 194 + annotationHeight 60 + 24
      final metrics = metricsFor(
        stepWith(annotationPosition: SpotlightAnnotationPosition.right),
      );

      expect(metrics.arrowStart.dy, 278);
    });

    test('arrowAboveAnnotation leaves from the top of the box instead', () {
      final metrics = metricsFor(
        stepWith(
          annotationPosition: SpotlightAnnotationPosition.right,
          arrowAboveAnnotation: true,
        ),
      );

      expect(metrics.arrowStart.dy, 194);
    });
  });

  group('SpotlightLayout — where the arrow ends', () {
    test('a left arrow ends clear of the target trailing edge', () {
      final metrics = metricsFor(
        stepWith(
          arrowDirection: SpotlightArrowDirection.left,
          spotlightShape: SpotlightShape.roundedRect,
        ),
      );

      expect(metrics.arrowEnd, const Offset(156, 224)); // 148 + 8
    });

    test('a right arrow ends clear of the target leading edge', () {
      final metrics = metricsFor(
        stepWith(
          arrowDirection: SpotlightArrowDirection.right,
          spotlightShape: SpotlightShape.roundedRect,
        ),
      );

      expect(metrics.arrowEnd, const Offset(92, 224)); // 100 − 8
    });

    test('an up arrow ends under the target when the annotation is below', () {
      final metrics = metricsFor(
        stepWith(spotlightShape: SpotlightShape.roundedRect),
      );

      expect(metrics.arrowEnd, const Offset(124, 256)); // 248 + 8
    });

    test('a down arrow ends above the target', () {
      final metrics = metricsFor(
        stepWith(
          arrowDirection: SpotlightArrowDirection.down,
          spotlightShape: SpotlightShape.roundedRect,
        ),
      );

      expect(metrics.arrowEnd, const Offset(124, 192)); // 200 − 8
    });

    test(
      'a circle step ends on the spotlight edge, pointing back at the text',
      () {
        // No rect to clear, so the end sits radius + 8 away from the centre on
        // the line to the annotation.
        final metrics = metricsFor(stepWith());
        final toText = metrics.arrowStart - center;

        expect((metrics.arrowEnd - center).distance, closeTo(52, 0.0001));
        expect(
          (metrics.arrowEnd - center).direction,
          closeTo(toText.direction, 0.0001),
        );
      },
    );

    test('a left arrow on a circle step ends beside it', () {
      final metrics = metricsFor(
        stepWith(arrowDirection: SpotlightArrowDirection.left),
      );

      expect(metrics.arrowEnd, const Offset(176, 224)); // 124 + 44 + 8
    });
  });

  group('SpotlightLayout — no target', () {
    test('an unresolved target leaves the geometry centred on the origin', () {
      final metrics = metricsFor(stepWith(), targetBounds: null);

      expect(metrics.paddedRect, isNull);
      expect(metrics.annotationTop, 56); // 0 + 44 + 12
      expect(metrics.screenSize, screen);
    });
  });
}
