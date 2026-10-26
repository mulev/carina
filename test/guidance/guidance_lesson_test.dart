// New. The donor's `Tip` is covered only through its service's suite; the two
// things carina changed — copy resolved from a `BuildContext`, a surface that
// is a value rather than an enum member — are asserted here.
import 'package:carina/guidance.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const reader = GuidanceSurface('reader', earnedCap: 2);

  GuidanceLesson lessonWith({
    required bool Function(GuidanceContext context, GuidanceProgress progress)
    trigger,
    GuidanceFeature? teaches,
  }) => GuidanceLesson(
    id: 'lesson_reader_chapters',
    surface: reader,
    tier: GuidanceTier.earned,
    copy: (context) => 'contents copy',
    trigger: trigger,
    teaches: teaches,
  );

  group('trigger', () {
    test('the default answers true for any situation', () {
      // Built without a trigger on purpose: the default is the thing under
      // test, so the helper above cannot stand in for it.
      final lesson = GuidanceLesson(
        id: 'lesson_reader_chapters',
        surface: reader,
        tier: GuidanceTier.earned,
        copy: (context) => 'contents copy',
      );

      expect(
        lesson.trigger(const GuidanceContext(), const GuidanceProgress()),
        isTrue,
      );
    });

    test('a declared trigger is handed the context and the progress', () {
      GuidanceContext? seenContext;
      GuidanceProgress? seenProgress;
      final lesson = lessonWith(
        trigger: (context, progress) {
          seenContext = context;
          seenProgress = progress;
          return progress.counter('chapters_read') >= 3;
        },
      );
      const context = GuidanceContext(sessionTime: Duration(minutes: 2));
      const progress = GuidanceProgress(counters: {'chapters_read': 3});

      expect(lesson.trigger(context, progress), isTrue);
      expect(seenContext, same(context));
      expect(seenProgress, same(progress));
    });

    test('the two arrive separately because they come from two places', () {
      // The call site knows the live screen state; the engine reads the
      // persisted counters. A trigger that mixes them is still one call.
      final lesson = lessonWith(
        trigger: (context, progress) =>
            context.anchorVisible && progress.counter('chapters_read') >= 1,
      );

      expect(
        lesson.trigger(
          const GuidanceContext(anchorVisible: false),
          const GuidanceProgress(counters: {'chapters_read': 4}),
        ),
        isFalse,
      );
    });
  });

  group('teaches', () {
    test('a lesson that teaches nothing declares no feature', () {
      expect(lessonWith(trigger: (context, progress) => true).teaches, isNull);
    });

    test('a lesson that teaches a control names it', () {
      expect(
        lessonWith(
          trigger: (context, progress) => true,
          teaches: const GuidanceFeature('reader_toc'),
        ).teaches,
        const GuidanceFeature('reader_toc'),
      );
    });
  });

  testWidgets('copy resolves against the context it is handed', (tester) async {
    // Carina never supplies a lesson's sentence: the app resolves it from its
    // own localizations at render time, so a language change mid-session
    // cannot leave a lesson speaking the previous locale.
    final lesson = GuidanceLesson(
      id: 'lesson_reader_chapters',
      surface: reader,
      tier: GuidanceTier.earned,
      copy: (context) =>
          Directionality.of(context) == TextDirection.rtl ? 'rtl' : 'ltr',
    );
    late BuildContext captured;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Builder(
          builder: (context) {
            captured = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(lesson.copy(captured), 'rtl');
  });
}
