// New. The spotlight's half of the presenter seam: komiro ran its tours
// directly, with nothing deciding whether the tour was owed at all.
import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const surface = GuidanceSurface('collection', earnedCap: 2);

  final lesson = GuidanceLesson(
    id: 'lesson_collection_tour',
    surface: surface,
    tier: GuidanceTier.earned,
    copy: (context) => 'A short tour of the shelf.',
  );

  final firstTarget = GlobalKey(debugLabel: 'first');
  final secondTarget = GlobalKey(debugLabel: 'second');

  List<SpotlightStep> twoSteps(GuidanceLesson lesson) => [
    SpotlightStep(
      targetKey: firstTarget,
      annotationText: 'Step one of ${lesson.id}',
      arrowDirection: SpotlightArrowDirection.up,
    ),
    SpotlightStep(
      targetKey: secondTarget,
      annotationText: 'Step two',
      arrowDirection: SpotlightArrowDirection.up,
    ),
  ];

  Future<void> pumpPresenter(
    WidgetTester tester, {
    required SpotlightPresenter presenter,
    VoidCallback? onDismiss,
    VoidCallback? onCompleted,
  }) async {
    final presentation = GuidancePresentation(
      lesson: lesson,
      target: const Rect.fromLTWH(100, 200, 48, 48),
      obstructions: EdgeInsets.zero,
      onDismiss: onDismiss ?? () {},
      onCompleted: onCompleted ?? () {},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                left: 100,
                top: 200,
                child: SizedBox(key: firstTarget, width: 48, height: 48),
              ),
              Positioned(
                left: 200,
                top: 200,
                child: SizedBox(key: secondTarget, width: 48, height: 48),
              ),
              Builder(
                builder: (context) => presenter.build(context, presentation),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the app decides what a lesson expands to', (tester) async {
    GuidanceLesson? asked;
    await pumpPresenter(
      tester,
      presenter: SpotlightPresenter(
        stepsFor: (lesson) {
          asked = lesson;
          return twoSteps(lesson);
        },
      ),
    );

    expect(asked, same(lesson));
    expect(find.text('Step one of lesson_collection_tour'), findsOneWidget);
  });

  testWidgets('walking the sequence to its end completes the lesson', (
    tester,
  ) async {
    var dismissed = 0;
    var completed = 0;
    await pumpPresenter(
      tester,
      presenter: SpotlightPresenter(stepsFor: twoSteps),
      onDismiss: () => dismissed++,
      onCompleted: () => completed++,
    );

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Step two'), findsOneWidget);
    expect(completed, 0);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(completed, 1);
    expect(dismissed, 0);
  });

  testWidgets('skipping the sequence dismisses the lesson', (tester) async {
    var dismissed = 0;
    var completed = 0;
    await pumpPresenter(
      tester,
      presenter: SpotlightPresenter(stepsFor: twoSteps),
      onDismiss: () => dismissed++,
      onCompleted: () => completed++,
    );

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(dismissed, 1);
    expect(completed, 0);
  });

  testWidgets('the app may supply the face the annotation is drawn in', (
    tester,
  ) async {
    const style = TextStyle(fontSize: 26, color: Colors.amber);
    await pumpPresenter(
      tester,
      presenter: SpotlightPresenter(stepsFor: twoSteps, annotationStyle: style),
    );

    expect(
      tester
          .widget<Text>(find.text('Step one of lesson_collection_tour'))
          .style,
      style,
    );
  });
}
