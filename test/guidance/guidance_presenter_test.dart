// New. The seam that makes "one engine, two renderers" real had no donor:
// fablum's host built `DSTipNote` directly.
import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recording_presenter.dart';

void main() {
  const reader = GuidanceSurface('reader', earnedCap: 2);

  final lesson = GuidanceLesson(
    id: 'lesson_reader_chapters',
    surface: reader,
    tier: GuidanceTier.earned,
    copy: (context) => 'contents copy',
  );

  GuidancePresentation presentationWith({
    GlobalKey? paintedKey,
    VoidCallback? onDismiss,
    VoidCallback? onCompleted,
  }) => GuidancePresentation(
    lesson: lesson,
    target: const Rect.fromLTWH(10, 20, 40, 40),
    obstructions: const EdgeInsets.only(bottom: 120),
    paintedKey: paintedKey ?? GlobalKey(),
    onDismiss: onDismiss ?? () {},
    onCompleted: onCompleted ?? () {},
  );

  test('a presentation carries what a renderer needs and nothing else', () {
    final paintedKey = GlobalKey(debugLabel: 'painted');
    final presentation = presentationWith(paintedKey: paintedKey);

    expect(presentation.lesson, same(lesson));
    expect(presentation.target, const Rect.fromLTWH(10, 20, 40, 40));
    expect(presentation.obstructions, const EdgeInsets.only(bottom: 120));
    expect(presentation.paintedKey, same(paintedKey));
  });

  test('each exit fires the callback it was given', () {
    var dismissed = 0;
    var completed = 0;
    final presentation = presentationWith(
      onDismiss: () => dismissed++,
      onCompleted: () => completed++,
    );

    presentation.onDismiss();

    expect(dismissed, 1);
    expect(completed, 0);

    presentation.onCompleted();

    expect(completed, 1);
  });

  testWidgets('a presenter is handed the presentation it renders from', (
    tester,
  ) async {
    final presenter = RecordingPresenter();
    final presentation = presentationWith();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => presenter.build(context, presentation),
        ),
      ),
    );

    expect(presenter.last, same(presentation));
    expect(find.text('contents copy'), findsOneWidget);
  });

  testWidgets('a renderer resolves the copy against its own context', (
    tester,
  ) async {
    // Carina never supplies the sentence, so the only moment it exists is
    // inside a renderer's build.
    final presenter = RecordingPresenter();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => presenter.build(context, presentationWith()),
        ),
      ),
    );

    expect(find.text('contents copy'), findsOneWidget);
  });
}
