// Ported from fablum's `test/features/tips/services/tip_service_test.dart`
// (980 lines). Three rows could not port as written, because the reasons they
// name no longer exist: `audioPlaying` and `ttsPlaying` are one
// [FakeGuidanceInhibitor] each, asserting the refusal carries the inhibitor's
// own reason string, and `carSurface` is a muted surface asserting
// `surface_muted`. Every other row — already_shown, retired_by_migration,
// surface_cap, global_cap, the two-offer cap, the re-arm window, the gated
// ledger races and the broken-reset paths — ports with vocabulary only.
import 'dart:async';

import 'package:carina/guidance.dart';
import 'package:carina/observability.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_guidance_inhibitor.dart';
import 'fake_guidance_ledger.dart';
import 'fake_guidance_progress_tracker.dart';

/// One row of the suppression matrix per test. Every collaborator is
/// injected, so nothing here pumps a widget or resets a singleton.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(CarinaLogger.enableTestMode);

  const reader = GuidanceSurface('reader', earnedCap: 2);
  const collection = GuidanceSurface('collection', earnedCap: 1);
  const player = GuidanceSurface('audio_player', unconditionalCap: 1);
  const car = GuidanceSurface('car');

  /// The lifetime earned budget these cases are written against — fablum's
  /// `maxEarnedTips`, which is now the app's number rather than carina's.
  const earnedBudget = 4;

  late FakeGuidanceLedger ledger;
  late FakeGuidanceProgressTracker tracker;

  GuidanceLesson readerLesson({
    String id = 'lesson_reader_chapters',
    GuidanceTier tier = GuidanceTier.earned,
    GuidanceFeature? teaches,
  }) => GuidanceLesson(
    id: id,
    surface: reader,
    tier: tier,
    copy: (context) => 'reader copy',
    teaches: teaches,
  );

  GuidanceEngine engineWith(
    List<GuidanceLesson> catalog, {
    List<GuidanceInhibitor> inhibitors = const [],
    AnalyticsService? analytics,
  }) => GuidanceEngine(
    ledger: ledger,
    tracker: tracker,
    catalog: catalog,
    earnedBudget: earnedBudget,
    inhibitors: inhibitors,
    analytics: analytics,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ledger = FakeGuidanceLedger();
    tracker = FakeGuidanceProgressTracker();
  });

  group('row 1a — the lesson has already been shown', () {
    test('is refused as already_shown', () async {
      final lesson = readerLesson();
      ledger.statuses[lesson.id] = GuidanceLedgerStatus.shown;
      final engine = engineWith([lesson]);

      final candidate = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(
        await engine.reasonToRefuse(
          lesson,
          const GuidanceContext(),
          status: await ledger.statusFor(lesson.id),
        ),
        GuidanceRefusal.alreadyShown,
      );
    });
  });

  group('row 1b — a migration already retired it', () {
    test('is refused as retired_by_migration, not already_shown', () async {
      final lesson = readerLesson();
      ledger.statuses[lesson.id] = GuidanceLedgerStatus.retired;
      final engine = engineWith([lesson]);

      final candidate = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(
        await engine.reasonToRefuse(
          lesson,
          const GuidanceContext(),
          status: await ledger.statusFor(lesson.id),
        ),
        GuidanceRefusal.retired,
      );
    });
  });

  group('row 2 — a second lesson on the same surface', () {
    test('is offered in the same launch once the first is banked', () async {
      final first = readerLesson();
      // Both earned, and this surface's earned budget is 2, so the budget
      // cannot be what refuses the second one either.
      final second = readerLesson(id: 'lesson_reader_settings');
      final engine = engineWith([first, second]);

      await engine.markShown(first);
      ledger.statuses[first.id] = GuidanceLedgerStatus.shown;

      final candidate = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(candidate, same(second));
      expect(
        await engine.reasonToRefuse(second, const GuidanceContext()),
        isNull,
      );
    });
  });

  group("row 3 — the surface's tier budget is spent", () {
    test('is refused as surface_cap', () async {
      final first = readerLesson();
      final second = readerLesson(id: 'lesson_reader_settings');
      final third = readerLesson(id: 'lesson_reader_third');
      ledger.statuses[first.id] = GuidanceLedgerStatus.shown;
      ledger.statuses[second.id] = GuidanceLedgerStatus.shown;
      final engine = engineWith([first, second, third]);

      final candidate = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(
        await engine.reasonToRefuse(third, const GuidanceContext()),
        GuidanceRefusal.surfaceCap,
      );
    });

    test(
      'a tier the surface budgets nothing for is refused the same way',
      () async {
        // Nothing is shown and nothing inhibits: the cap of 0 is the whole
        // refusal. A surface with an earned budget and no unconditional one is
        // the shape that stops an unearned lesson landing on a reading page.
        final lesson = readerLesson(
          id: 'lesson_reader_unearned',
          tier: GuidanceTier.unconditional,
        );
        final engine = engineWith([lesson]);

        final candidate = await engine.candidateFor(
          reader,
          context: const GuidanceContext(),
        );

        expect(candidate, isNull);
        expect(
          await engine.reasonToRefuse(lesson, const GuidanceContext()),
          GuidanceRefusal.surfaceCap,
        );
      },
    );
  });

  group('rows 4 and 5 — something more important is happening', () {
    test('an app-level inhibitor refuses with its own reason', () async {
      final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;
      final lesson = readerLesson();
      final engine = engineWith([lesson], inhibitors: [audio]);

      final candidate = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(
        await engine.reasonToRefuse(lesson, const GuidanceContext()),
        const GuidanceRefusal('audio_playing'),
      );
    });

    test('a call-site inhibitor refuses too', () async {
      // fablum's per-call `screenTtsPlaying`: a controller bound to this
      // screen rather than to the app.
      final speaking = FakeGuidanceInhibitor('tts_playing')..isActive = true;
      final context = GuidanceContext(inhibitors: [speaking]);
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      expect(await engine.candidateFor(reader, context: context), isNull);
      expect(
        await engine.reasonToRefuse(lesson, context),
        const GuidanceRefusal('tts_playing'),
      );
    });

    test(
      'call-site inhibitors are read in addition to engine-level ones',
      () async {
        final audio = FakeGuidanceInhibitor('audio_playing');
        final speaking = FakeGuidanceInhibitor('tts_playing')..isActive = true;
        final lesson = readerLesson();
        final engine = engineWith([lesson], inhibitors: [audio]);

        expect(
          await engine.reasonToRefuse(
            lesson,
            GuidanceContext(inhibitors: [speaking]),
          ),
          const GuidanceRefusal('tts_playing'),
        );
      },
    );

    test('an inactive inhibitor refuses nothing', () async {
      final audio = FakeGuidanceInhibitor('audio_playing');
      final lesson = readerLesson();
      final engine = engineWith([lesson], inhibitors: [audio]);

      expect(
        await engine.candidateFor(reader, context: const GuidanceContext()),
        same(lesson),
      );
    });
  });

  group('row 6 — a muted surface', () {
    test('never yields a lesson, even with a fresh ledger', () async {
      // fablum's car head unit, generalised: both caps zero, refused by name
      // rather than by cap so the log says prohibition rather than budget.
      final lesson = GuidanceLesson(
        id: 'lesson_car_browse',
        surface: car,
        tier: GuidanceTier.unconditional,
        copy: (context) => 'car copy',
      );
      final engine = engineWith([lesson]);

      final candidate = await engine.candidateFor(
        car,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(
        await engine.reasonToRefuse(lesson, const GuidanceContext()),
        GuidanceRefusal.surfaceMuted,
      );
    });
  });

  group('row 7 — the lifetime earned budget is spent', () {
    test('is refused as global_cap', () async {
      // The whole lifetime budget spent outside this catalog, so the
      // per-surface count cannot be what refuses it.
      for (var i = 0; i < earnedBudget; i++) {
        ledger.shown['lesson_$i'] = GuidanceTier.earned;
      }
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      final candidate = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(
        await engine.reasonToRefuse(lesson, const GuidanceContext()),
        GuidanceRefusal.globalCap,
      );
    });
  });

  group('row 8 — nothing refuses it', () {
    test('returns the lesson and refuses it for nothing', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      final candidate = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(candidate, same(lesson));
      expect(
        await engine.reasonToRefuse(lesson, const GuidanceContext()),
        isNull,
      );
      // Asking does not consume it: no offer row until the host confirms.
      expect(ledger.offers[lesson.id], isNull);
    });
  });

  group('asking does not consume', () {
    test('asking twice without markShown returns the same lesson', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      final first = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );
      final second = await engine.candidateFor(
        reader,
        context: const GuidanceContext(),
      );

      expect(first, same(lesson));
      expect(second, same(lesson));
    });

    test(
      'a lesson an inhibitor suppressed is offered once it clears',
      () async {
        final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;
        final lesson = readerLesson();
        final engine = engineWith([lesson], inhibitors: [audio]);

        expect(
          await engine.candidateFor(reader, context: const GuidanceContext()),
          isNull,
        );

        audio.isActive = false;

        expect(
          await engine.candidateFor(reader, context: const GuidanceContext()),
          same(lesson),
        );
      },
    );
  });

  group('a surface with no lessons', () {
    test('returns null and records nothing', () async {
      final engine = engineWith([readerLesson()]);

      final candidate = await engine.candidateFor(
        collection,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(ledger.offers, isEmpty);
    });
  });

  group('markShown', () {
    test('the first offer counts and leaves the lesson offerable', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      await engine.markShown(lesson);

      expect(ledger.offers[lesson.id], 1);
      // The offer is not the lesson: a presentation taken down before it was
      // read has to be offerable again, which is the whole point of the
      // second prefix.
      expect(ledger.statuses[lesson.id], isNull);
    });

    test('the second offer spends the lesson however it ended', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      await engine.markShown(lesson);
      await engine.markShown(lesson);

      expect(ledger.offers[lesson.id], 2);
      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
      expect(ledger.shown[lesson.id], GuidanceTier.earned);
    });

    test('the cap the app sets is the cap the ledger is given', () async {
      final lesson = readerLesson();
      final engine = GuidanceEngine(
        ledger: ledger,
        tracker: tracker,
        catalog: [lesson],
        earnedBudget: earnedBudget,
        offerCap: 1,
      );

      await engine.markShown(lesson);

      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
    });

    test('an app that sets no cap gets the declared default', () async {
      final engine = GuidanceEngine(
        ledger: ledger,
        tracker: tracker,
        catalog: [readerLesson()],
        earnedBudget: earnedBudget,
      );

      expect(engine.offerCap, GuidanceEngine.maxOffers);
    });
  });

  group('markTaught', () {
    test('closes a lesson that has only been offered', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);
      await engine.markShown(lesson);

      await engine.markTaught(lesson);

      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
      expect(ledger.shown[lesson.id], GuidanceTier.earned);
      // The lesson is not a second offer.
      expect(ledger.offers[lesson.id], 1);
    });

    test('records nothing inside the reset window', () async {
      final gated = _GatedResetLedger();
      ledger = gated;
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      final resetting = engine.showGuidanceAgain();
      await Future<void>.delayed(Duration.zero);
      // The presentation has stood long enough to be read, in the window the
      // re-arm is about to take it off the screen in.
      await engine.markTaught(lesson);
      gated.gates.single.complete();
      await resetting;

      expect(gated.statuses[lesson.id], isNull);
    });

    test('teaching the same lesson twice is harmless', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      await engine.markTaught(lesson);
      await engine.markTaught(lesson);

      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
      expect(await ledger.shownCount(tier: GuidanceTier.earned), 1);
    });
  });

  group('markCompleted', () {
    test('writes the shown row', () async {
      final lesson = readerLesson(tier: GuidanceTier.unconditional);
      final engine = engineWith([lesson]);
      await engine.markShown(lesson);

      await engine.markCompleted(lesson);

      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
      expect(ledger.shown[lesson.id], GuidanceTier.unconditional);
    });

    test('records nothing inside an open re-arm window', () async {
      final gated = _GatedResetLedger();
      ledger = gated;
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      final resetting = engine.showGuidanceAgain();
      await Future<void>.delayed(Duration.zero);
      await engine.markCompleted(lesson);
      gated.gates.single.complete();
      await resetting;

      expect(gated.statuses[lesson.id], isNull);
    });
  });

  group('analytics', () {
    test('an offer, a dismissal and a completion are each one event', () async {
      final analytics = _RecordingAnalytics();
      final lesson = readerLesson();
      final engine = engineWith([lesson], analytics: analytics);

      await engine.markShown(lesson);
      await engine.markTaught(lesson);
      await engine.markCompleted(lesson);

      expect(analytics.events.map((event) => event.name), [
        'guidance_offered',
        'guidance_dismissed',
        'guidance_completed',
      ]);
    });

    test(
      'an event carries the lesson, its surface and its tier — never copy',
      () async {
        final analytics = _RecordingAnalytics();
        final lesson = readerLesson();
        final engine = engineWith([lesson], analytics: analytics);

        await engine.markShown(lesson);

        expect(analytics.events.single.parameters, {
          'lesson_id': 'lesson_reader_chapters',
          'surface': 'reader',
          'tier': 'earned',
        });
      },
    );

    test('nothing is emitted for a record the re-arm window refused', () async {
      final analytics = _RecordingAnalytics();
      final gated = _GatedResetLedger();
      ledger = gated;
      final lesson = readerLesson();
      final engine = engineWith([lesson], analytics: analytics);

      final resetting = engine.showGuidanceAgain();
      await Future<void>.delayed(Duration.zero);
      await engine.markShown(lesson);
      await engine.markTaught(lesson);
      gated.gates.single.complete();
      await resetting;

      expect(analytics.events, isEmpty);
    });

    test('an app that installed no backend is not a special case', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      await engine.markShown(lesson);

      expect(ledger.offers[lesson.id], 1);
    });
  });

  group('triggers', () {
    test(
      'a lesson whose trigger refuses the context is not a candidate',
      () async {
        final lesson = GuidanceLesson(
          id: 'lesson_reader_earned',
          surface: reader,
          tier: GuidanceTier.earned,
          copy: (context) => 'earned copy',
          trigger: (context, progress) => false,
        );
        final engine = engineWith([lesson]);

        expect(
          await engine.candidateFor(reader, context: const GuidanceContext()),
          isNull,
        );
      },
    );

    test('the trigger is handed the counters the tracker holds', () async {
      final lesson = GuidanceLesson(
        id: 'lesson_reader_earned',
        surface: reader,
        tier: GuidanceTier.earned,
        copy: (context) => 'earned copy',
        trigger: (context, progress) => progress.counter('chapters_read') >= 3,
      );
      final engine = engineWith([lesson]);
      tracker.counters['chapters_read'] = 2;

      expect(
        await engine.candidateFor(reader, context: const GuidanceContext()),
        isNull,
      );

      tracker.counters['chapters_read'] = 3;

      expect(
        await engine.candidateFor(reader, context: const GuidanceContext()),
        same(lesson),
      );
    });

    test(
      'the trigger is handed the live context the call site passed',
      () async {
        final lesson = GuidanceLesson(
          id: 'lesson_reader_earned',
          surface: reader,
          tier: GuidanceTier.earned,
          copy: (context) => 'earned copy',
          trigger: (context, progress) =>
              context.sessionTime >= const Duration(minutes: 5),
        );
        final engine = engineWith([lesson]);

        expect(
          await engine.candidateFor(reader, context: const GuidanceContext()),
          isNull,
        );
        expect(
          await engine.candidateFor(
            reader,
            context: const GuidanceContext(sessionTime: Duration(minutes: 6)),
          ),
          same(lesson),
        );
      },
    );
  });

  group('the feature a lesson teaches', () {
    test(
      'a lesson whose feature is already used is skipped, not refused',
      () async {
        const toc = GuidanceFeature('reader_toc');
        final used = readerLesson(teaches: toc);
        final next = readerLesson(id: 'lesson_reader_settings');
        final engine = engineWith([used, next]);
        tracker.usedFeatures.add(toc);

        final candidate = await engine.candidateFor(
          reader,
          context: const GuidanceContext(),
        );

        // Skipped rather than refused, exactly like a trigger returning false:
        // a user who found the control on their own is not refusing the lesson,
        // and a refusal would spend the surface's whole turn on them.
        expect(candidate, same(next));
      },
    );

    test('the same lesson is offered while the feature is unused', () async {
      final lesson = readerLesson(teaches: const GuidanceFeature('reader_toc'));

      expect(
        await engineWith([
          lesson,
        ]).candidateFor(reader, context: const GuidanceContext()),
        same(lesson),
      );
    });

    test('an unconditional lesson is subject to the clause too', () async {
      const minimize = GuidanceFeature('player_minimize');
      final lesson = GuidanceLesson(
        id: 'lesson_player_minimize',
        surface: player,
        tier: GuidanceTier.unconditional,
        copy: (context) => 'player copy',
        teaches: minimize,
      );
      final engine = engineWith([lesson]);
      tracker.usedFeatures.add(minimize);

      expect(
        await engine.candidateFor(player, context: const GuidanceContext()),
        isNull,
      );
    });

    test('a lesson that teaches nothing is never refused for it', () async {
      final lesson = readerLesson();
      tracker.usedFeatures.addAll(const [
        GuidanceFeature('reader_toc'),
        GuidanceFeature('reader_settings'),
      ]);

      expect(
        await engineWith([
          lesson,
        ]).candidateFor(reader, context: const GuidanceContext()),
        same(lesson),
      );
    });
  });

  group('an earned lesson obeys the rest of the matrix', () {
    test('it waits while an inhibitor is active', () async {
      final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;
      final lesson = readerLesson();
      final engine = engineWith([lesson], inhibitors: [audio]);

      expect(
        await engine.candidateFor(reader, context: const GuidanceContext()),
        isNull,
      );
      expect(
        await engine.reasonToRefuse(lesson, const GuidanceContext()),
        const GuidanceRefusal('audio_playing'),
      );
    });

    test("a second lesson is refused by its surface's cap of one", () async {
      final spent = GuidanceLesson(
        id: 'lesson_collection_long_press',
        surface: collection,
        tier: GuidanceTier.earned,
        copy: (context) => 'collection copy',
      );
      final next = GuidanceLesson(
        id: 'lesson_collection_second',
        surface: collection,
        tier: GuidanceTier.earned,
        copy: (context) => 'other collection copy',
      );
      ledger.statuses[spent.id] = GuidanceLedgerStatus.shown;
      final engine = engineWith([spent, next]);

      final candidate = await engine.candidateFor(
        collection,
        context: const GuidanceContext(),
      );

      expect(candidate, isNull);
      expect(
        await engine.reasonToRefuse(next, const GuidanceContext()),
        GuidanceRefusal.surfaceCap,
      );
    });
  });

  group('the lifetime earned budget', () {
    test(
      'an unconditional lesson still fires once the budget is spent',
      () async {
        ledger.shown
          ..['lesson_a'] = GuidanceTier.earned
          ..['lesson_b'] = GuidanceTier.earned
          ..['lesson_c'] = GuidanceTier.earned
          ..['lesson_d'] = GuidanceTier.earned;
        final lesson = GuidanceLesson(
          id: 'lesson_player_minimize',
          surface: player,
          tier: GuidanceTier.unconditional,
          copy: (context) => 'player copy',
        );
        final engine = engineWith([lesson]);

        expect(
          await engine.candidateFor(player, context: const GuidanceContext()),
          same(lesson),
        );
      },
    );

    test('a retired lesson never counted against it', () async {
      // What `markRetired` is for: an upgrader whose previous onboarding
      // taught three lessons still gets the fourth a fresh install would.
      final realLedger = GuidanceLedger();
      for (final id in ['lesson_a', 'lesson_b', 'lesson_c']) {
        await realLedger.markRetired(id);
      }
      final fourth = readerLesson(id: 'lesson_reader_fourth');
      final engine = GuidanceEngine(
        ledger: realLedger,
        tracker: tracker,
        catalog: [fourth],
        earnedBudget: earnedBudget,
      );

      expect(
        await engine.candidateFor(reader, context: const GuidanceContext()),
        same(fourth),
      );
    });
  });

  group('showGuidanceAgain', () {
    test('re-arms a lesson the user has already been shown', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);
      await engine.markShown(lesson);

      await engine.showGuidanceAgain();

      expect(
        await engine.candidateFor(reader, context: const GuidanceContext()),
        same(lesson),
      );
    });

    test('forgets the behaviour that disqualified an earned lesson', () async {
      const toc = GuidanceFeature('reader_toc');
      final engine = engineWith([readerLesson()]);
      tracker.counters['chapters_read'] = 12;
      tracker.usedFeatures.add(toc);

      await engine.showGuidanceAgain();

      final progress = await tracker.snapshot();
      expect(progress.counter('chapters_read'), 0);
      expect(progress.usedFeatures, isEmpty);
    });

    test('keeps a counter the app set, so its lesson comes back', () async {
      // The real tracker keeps a `set` counter through a reset: it is current
      // state, not behaviour.
      const contextMenu = GuidanceFeature('collection_context_menu');
      final lesson = GuidanceLesson(
        id: 'lesson_collection_long_press',
        surface: collection,
        tier: GuidanceTier.earned,
        copy: (context) => 'collection copy',
        trigger: (context, progress) =>
            progress.counter('item_count') >= 5 &&
            !progress.hasUsed(contextMenu),
      );
      final engine = engineWith([lesson]);
      tracker.state['item_count'] = 5;
      tracker.usedFeatures.add(contextMenu);

      await engine.showGuidanceAgain();

      expect(
        await engine.candidateFor(collection, context: const GuidanceContext()),
        same(lesson),
      );
    });

    test('re-arms every surface, not just one', () async {
      final readerSide = readerLesson();
      final playerSide = GuidanceLesson(
        id: 'lesson_player_minimize',
        surface: player,
        tier: GuidanceTier.unconditional,
        copy: (context) => 'player copy',
      );
      final engine = engineWith([readerSide, playerSide]);
      // Both surfaces closed, so a reset that re-armed only the one it
      // happened to see would leave the other refused for good.
      await engine.markShown(readerSide);
      await engine.markTaught(readerSide);
      await engine.markShown(playerSide);
      await engine.markTaught(playerSide);

      await engine.showGuidanceAgain();

      expect(
        await engine.candidateFor(reader, context: const GuidanceContext()),
        same(readerSide),
      );
      expect(
        await engine.candidateFor(player, context: const GuidanceContext()),
        same(playerSide),
      );
    });
  });

  group('the re-arm signal', () {
    test('fires once when guidance is shown again', () async {
      final engine = engineWith([readerLesson()]);
      var fired = 0;
      engine.rearmed.addListener(() => fired++);

      await engine.showGuidanceAgain();

      expect(fired, 1);
    });

    test('arrives after both stores are already clear', () async {
      const toc = GuidanceFeature('reader_toc');
      final lesson = readerLesson();
      final engine = engineWith([lesson]);
      await engine.markShown(lesson);
      tracker.counters['chapters_read'] = 12;
      tracker.usedFeatures.add(toc);

      // A host re-asks the instant this fires. If the signal ran before the
      // resets completed, the host would read the ledger it was told to
      // forget.
      Map<String, GuidanceLedgerStatus>? statusesWhenTold;
      num? chaptersWhenTold;
      engine.rearmed.addListener(() {
        statusesWhenTold = Map.of(ledger.statuses);
        chaptersWhenTold = tracker.counters['chapters_read'];
      });

      await engine.showGuidanceAgain();

      expect(statusesWhenTold, isEmpty);
      expect(chaptersWhenTold, isNull);
    });
  });

  group('the reset window', () {
    test(
      'a lesson recorded inside the window is not recorded at all',
      () async {
        final gated = _GatedResetLedger();
        ledger = gated;
        final lesson = readerLesson();
        final engine = engineWith([lesson]);

        final resetting = engine.showGuidanceAgain();
        await Future<void>.delayed(Duration.zero);
        // The host's presentation is on screen and it confirms the lesson, in
        // the window the re-arm is still open.
        final recorded = await engine.markShown(lesson);
        gated.gates.single.complete();
        await resetting;

        // Nothing written, and the caller is told so — the host needs that
        // answer to keep a lesson off a row that was never counted.
        expect(recorded, isFalse);
        expect(gated.offers[lesson.id], isNull);
        expect(
          await engine.candidateFor(reader, context: const GuidanceContext()),
          same(lesson),
        );
      },
    );

    test('the answer follows the row, not the clock', () async {
      final gated = _GatedWriteLedger();
      ledger = gated;
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      // A write already in flight when the run starts. This fake lands its
      // row after the run cleared — arbitrarily late, which the real ledger
      // cannot be — so the row survives and the caller has to be told so
      // rather than infer from the run that a row it can still see was
      // withdrawn.
      final recording = engine.markShown(lesson);
      await Future<void>.delayed(Duration.zero);
      final resetting = engine.showGuidanceAgain();
      gated.gate.complete();
      final recorded = await recording;
      await resetting;

      expect(gated.offers[lesson.id], 1);
      expect(recorded, isTrue);
    });

    test('a lesson shown after the run finishes is recorded', () async {
      final lesson = readerLesson();
      final engine = engineWith([lesson]);
      await engine.showGuidanceAgain();

      await engine.markShown(lesson);

      expect(ledger.offers[lesson.id], 1);
    });

    test('a second run keeps the window open until it finishes too', () async {
      final gated = _GatedResetLedger();
      ledger = gated;
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      final first = engine.showGuidanceAgain();
      final second = engine.showGuidanceAgain();
      await Future<void>.delayed(Duration.zero);
      // The second call's run finishes first, while the first is still
      // erasing.
      gated.gates[1].complete();
      await second;
      final recorded = await engine.markShown(lesson);
      gated.gates[0].complete();
      await first;

      expect(recorded, isFalse);
      expect(gated.offers[lesson.id], isNull);
    });

    test('a run that throws still closes the window', () async {
      ledger = _BrokenResetLedger();
      final lesson = readerLesson();
      final engine = engineWith([lesson]);

      await expectLater(engine.showGuidanceAgain(), throwsStateError);

      // Without the `finally` the window would stay open for the rest of the
      // launch and no lesson could ever be recorded again.
      expect(await engine.markShown(lesson), isTrue);
      expect(ledger.offers[lesson.id], 1);
    });

    test(
      'a write in flight through a run that throws is still counted',
      () async {
        final gated = _GatedWriteBrokenResetLedger();
        ledger = gated;
        final lesson = readerLesson();
        final engine = engineWith([lesson]);

        final recording = engine.markShown(lesson);
        await Future<void>.delayed(Duration.zero);
        // The expectation is attached in the same turn the run is started: its
        // failure lands a microtask later, and an unhandled one fails the test.
        final resetting = expectLater(
          engine.showGuidanceAgain(),
          throwsStateError,
        );
        gated.gate.complete();
        final recorded = await recording;
        await resetting;

        expect(gated.offers[lesson.id], 1);
        expect(recorded, isTrue);
      },
    );

    test('a write raced by a run leaves no row', () async {
      // The one case the fakes cannot answer: a real ledger against the real
      // store, with the write called first. The run's scan happens after the
      // write reaches the store, so the row is removed and the caller has to
      // be told the offer did not stick.
      final realLedger = GuidanceLedger();
      // Warms the store singleton, so what follows is decided by call order
      // rather than by who paid for the cold load.
      await realLedger.statusFor('warm');
      final lesson = readerLesson();
      final engine = GuidanceEngine(
        ledger: realLedger,
        tracker: tracker,
        catalog: [lesson],
        earnedBudget: earnedBudget,
      );

      final recording = engine.markShown(lesson);
      final resetting = engine.showGuidanceAgain();
      final recorded = await recording;
      await resetting;

      expect(await realLedger.offerCount(lesson.id), 0);
      expect(await realLedger.statusFor(lesson.id), GuidanceLedgerStatus.fresh);
      expect(recorded, isFalse);
    });
  });
}

/// One logged event.
typedef _Event = ({String name, Map<String, Object>? parameters});

/// An analytics backend that keeps what it was handed.
class _RecordingAnalytics extends NoOpAnalyticsService {
  final events = <_Event>[];

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async =>
      events.add((name: name, parameters: parameters));
}

/// A ledger whose resets can be held open one at a time, so a test can land a
/// `markShown` inside the window a reset is still running in — and can hold
/// two runs open at once, which is what a second tap on a Help row does.
class _GatedResetLedger extends FakeGuidanceLedger {
  final gates = <Completer<void>>[];

  @override
  Future<void> reset() async {
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    await super.reset();
  }
}

/// A ledger whose offer write can be held open, so a test can open a reset
/// window while a `markShown` is already in flight.
class _GatedWriteLedger extends FakeGuidanceLedger {
  final gate = Completer<void>();

  @override
  Future<int> markOffered(
    GuidanceLesson lesson, {
    required int offerCap,
  }) async {
    await gate.future;
    return super.markOffered(lesson, offerCap: offerCap);
  }
}

/// A ledger that is both: its write can be held open, and its reset fails.
/// The pair a re-arm that throws mid-write needs.
class _GatedWriteBrokenResetLedger extends _GatedWriteLedger {
  @override
  Future<void> reset() async => throw StateError('the store is gone');
}

/// A ledger whose reset fails, for the path where the window has to close on
/// the way out of an error.
class _BrokenResetLedger extends FakeGuidanceLedger {
  @override
  Future<void> reset() async => throw StateError('the store is gone');
}
