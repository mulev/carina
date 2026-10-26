// New. The note renderer's half of the presenter seam: the donor's host built
// `DSTipNote` itself, so nothing upstream chose a renderer.
import 'package:carina/design_system.dart';
import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const reader = GuidanceSurface('reader', earnedCap: 2);

  final lesson = GuidanceLesson(
    id: 'lesson_reader_chapters',
    surface: reader,
    tier: GuidanceTier.earned,
    copy: (context) => 'Jump to any chapter.',
  );

  GuidancePresentation presentationWith({
    VoidCallback? onDismiss,
    VoidCallback? onCompleted,
  }) => GuidancePresentation(
    lesson: lesson,
    target: const Rect.fromLTWH(100, 300, 100, 40),
    obstructions: const EdgeInsets.only(bottom: 120),
    onDismiss: onDismiss ?? () {},
    onCompleted: onCompleted ?? () {},
  );

  Future<void> pumpPresenter(
    WidgetTester tester,
    GuidancePresentation presentation,
  ) async {
    const presenter = InlineNotePresenter();
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Builder(
          builder: (context) => presenter.build(context, presentation),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders a note carrying the lesson resolved copy', (
    tester,
  ) async {
    await pumpPresenter(tester, presentationWith());

    final note = tester.widget<GuidanceNote>(find.byType(GuidanceNote));
    expect(note.message, 'Jump to any chapter.');
    expect(note.target, const Rect.fromLTWH(100, 300, 100, 40));
    expect(note.obstructions, const EdgeInsets.only(bottom: 120));
  });

  testWidgets('the note dismiss action takes the presentation dismiss exit', (
    tester,
  ) async {
    var dismissed = 0;
    var completed = 0;
    await pumpPresenter(
      tester,
      presentationWith(
        onDismiss: () => dismissed++,
        onCompleted: () => completed++,
      ),
    );

    await tester.tap(find.byKey(GuidanceNote.dismissKey));
    await tester.pump();

    expect(dismissed, 1);
    // A note has one exit. The control the lesson points at is what completes
    // it, and the host hears that from the tracker, never from here.
    expect(completed, 0);
  });
}
