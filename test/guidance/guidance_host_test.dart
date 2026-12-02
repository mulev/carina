// Ported from fablum's `test/features/tips/widgets/tip_host_test.dart` (1137
// lines). The donor's `DSTipNote` expectations become a recording stub
// presenter: what this suite is about is which lesson the host resolved, what
// it measured and which exit banked it — never how a renderer draws it. The
// geometry cases therefore assert the obstructions the host handed over
// instead of where a card landed, which is the same fact one seam earlier.
import 'dart:async';

import 'package:carina/design_system.dart';
import 'package:carina/guidance.dart';
import 'package:carina/utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_guidance_inhibitor.dart';
import 'fake_guidance_ledger.dart';
import 'fake_guidance_progress_tracker.dart';
import 'recording_presenter.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);

  const reader = GuidanceSurface('reader', earnedCap: 2);
  const collection = GuidanceSurface('collection', earnedCap: 1);
  const toc = GuidanceFeature('reader_toc');

  late FakeGuidanceLedger ledger;
  late FakeGuidanceProgressTracker tracker;
  late RecordingPresenter presenter;
  late int pageTaps;
  late GlobalKey defaultAnchor;

  // Earned, and it has to stay earned: this host is built on a surface whose
  // unconditional cap is 0, so an unconditional fixture would be refused
  // surface_cap and every case below would assert against an empty screen.
  //
  // It teaches the contents control, which is what the completion exit reads:
  // recording that feature while this presentation stands is the user acting
  // on it.
  final lesson = GuidanceLesson(
    id: 'lesson_reader_chapters',
    surface: reader,
    tier: GuidanceTier.earned,
    copy: (context) => 'contents copy',
    teaches: toc,
  );

  GuidanceEngine engineWith(
    List<GuidanceLesson> catalog, {
    List<GuidanceInhibitor> inhibitors = const [],
  }) => GuidanceEngine(
    ledger: ledger,
    tracker: tracker,
    catalog: catalog,
    earnedBudget: 4,
    inhibitors: inhibitors,
  );

  Widget host(
    GuidanceEngine engine, {
    GlobalKey? anchorKey,
    bool anchorless = false,
    bool mountAnchor = true,
    void Function(GuidanceLesson lesson)? onShown,
    Listenable? reofferOn,
    VoidCallback? onCleared,
    ValueListenable<bool>? anchorVisible,
  }) {
    // Every host in an app points its presentation at a control, so the
    // harness mounts one by default. `anchorless: true` hands the host no key
    // at all; `mountAnchor: false` hands it a key nothing carries.
    final key = anchorless ? null : (anchorKey ?? defaultAnchor);
    return MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            // Non-positioned and expanded, so the stack has its full size
            // from the first frame — the shape a host screen uses.
            SizedBox.expand(
              child: GestureDetector(
                onTap: () => pageTaps++,
                behavior: HitTestBehavior.opaque,
                child: const ColoredBox(color: Colors.white),
              ),
            ),
            if (key != null && mountAnchor)
              Positioned(
                top: 0,
                right: 0,
                child: SizedBox(key: key, width: 40, height: 40),
              ),
            GuidanceHost(
              engine: engine,
              surface: reader,
              presenter: presenter,
              anchorFor: key == null ? null : (lesson) => key,
              onShown: onShown,
              reofferOn: reofferOn,
              onCleared: onCleared,
              anchorVisible: anchorVisible,
            ),
          ],
        ),
      ),
    );
  }

  setUp(() {
    pageTaps = 0;
    defaultAnchor = GlobalKey();
    ledger = FakeGuidanceLedger();
    tracker = FakeGuidanceProgressTracker();
    presenter = RecordingPresenter();
  });

  testWidgets('renders the offered lesson and records the offer', (
    tester,
  ) async {
    await tester.pumpWidget(host(engineWith([lesson])));
    await tester.pumpAndSettle();

    expect(find.text('contents copy'), findsOneWidget);
    // The offer, not the lesson: it has been painted, not yet read.
    expect(ledger.offers[lesson.id], 1);
    expect(ledger.statuses[lesson.id], isNull);
  });

  testWidgets('draws the inline note when no presenter is named', (
    tester,
  ) async {
    // Every host in an app that has not chosen otherwise draws its lessons
    // as the inline note, so naming it at each mount is ceremony.
    final anchor = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Stack(
            children: [
              SizedBox.expand(child: Container(key: anchor)),
              GuidanceHost(
                engine: engineWith([lesson]),
                surface: reader,
                anchorFor: (lesson) => anchor,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsOneWidget);
    expect(find.text('contents copy'), findsOneWidget);
  });

  testWidgets('renders nothing when the engine refuses', (tester) async {
    ledger.statuses[lesson.id] = GuidanceLedgerStatus.shown;

    await tester.pumpWidget(host(engineWith([lesson])));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    expect(ledger.offers[lesson.id], isNull);
  });

  testWidgets('renders nothing when the surface has no lessons', (
    tester,
  ) async {
    await tester.pumpWidget(host(engineWith([])));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
  });

  testWidgets('a tap on the page underneath still reaches it', (tester) async {
    await tester.pumpWidget(host(engineWith([lesson])));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(20, 560));
    await tester.pump();

    expect(pageTaps, 1);
    // The tap reaching the page and the presentation surviving it are the
    // same fact.
    expect(find.byType(StubPresentation), findsOneWidget);
  });

  testWidgets('dismissing takes it down and banks that lesson', (tester) async {
    await tester.pumpWidget(host(engineWith([lesson])));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(StubPresentation.dismissKey));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    // Which lesson's row moved, and that no other row moved with it.
    expect(ledger.statuses, {lesson.id: GuidanceLedgerStatus.shown});
  });

  testWidgets('a presentation whose confirm a re-arm withdrew banks nothing', (
    tester,
  ) async {
    // The window is held open for the whole pump, so it goes up and its
    // confirm is refused — the state a re-arm leaves a host in for the
    // handful of round-trips it takes to erase both stores.
    final gated = _GatedResetLedger();
    ledger = gated;
    final engine = engineWith([lesson]);
    final resetting = engine.showGuidanceAgain();

    await tester.pumpWidget(host(engine));
    await tester.pumpAndSettle();
    expect(find.byType(StubPresentation), findsOneWidget);

    await tester.tap(find.byKey(StubPresentation.dismissKey));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    // The ledger never counted this as offered, so the dismissal must not
    // bank a lesson for it either.
    expect(gated.offers[lesson.id], isNull);
    expect(gated.statuses[lesson.id], isNull);

    gated.gate.complete();
    await resetting;
    await tester.pumpAndSettle();
  });

  testWidgets('the presentation reads normally with no Material ancestor', (
    tester,
  ) async {
    // A host may sit beside its Scaffold rather than inside it. Outside a
    // Material, WidgetsApp's fallback DefaultTextStyle merges a yellow double
    // underline into any inheriting text.
    final anchorKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          textDirection: TextDirection.ltr,
          children: [
            const SizedBox.expand(),
            Positioned(
              top: 0,
              right: 0,
              child: SizedBox(key: anchorKey, width: 40, height: 40),
            ),
            GuidanceHost(
              engine: engineWith([lesson]),
              surface: reader,
              presenter: presenter,
              anchorFor: (lesson) => anchorKey,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final rendered = tester.renderObject<RenderParagraph>(
      find.text('contents copy'),
    );
    expect(
      rendered.text.style?.decoration ?? TextDecoration.none,
      TextDecoration.none,
    );
  });

  testWidgets('aims the presentation at the anchor widget', (tester) async {
    final anchorKey = GlobalKey();

    await tester.pumpWidget(host(engineWith([lesson]), anchorKey: anchorKey));
    await tester.pumpAndSettle();

    expect(presenter.last?.target, tester.getRect(find.byKey(anchorKey)));
  });

  testWidgets('tells the caller which lesson reached the screen', (
    tester,
  ) async {
    final shown = <GuidanceLesson>[];

    await tester.pumpWidget(host(engineWith([lesson]), onShown: shown.add));
    await tester.pumpAndSettle();

    expect(shown, [lesson]);
  });

  testWidgets('says nothing when the engine refuses', (tester) async {
    ledger.statuses[lesson.id] = GuidanceLedgerStatus.shown;
    final shown = <GuidanceLesson>[];

    await tester.pumpWidget(host(engineWith([lesson]), onShown: shown.add));
    await tester.pumpAndSettle();

    expect(shown, isEmpty);
  });

  testWidgets('a lesson whose anchor resolves to nothing shows nothing and '
      'records nothing', (tester) async {
    await tester.pumpWidget(host(engineWith([lesson]), anchorless: true));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    // It never reached the screen, so the offer would spend a slot on
    // nothing.
    expect(ledger.offers[lesson.id], isNull);
    expect(ledger.statuses[lesson.id], isNull);
    // The assert lands in _offer's catch, which is what keeps a wiring defect
    // from taking the screen down with it.
    expect(tester.takeException(), isNull);
  });

  testWidgets('a lesson whose anchor is never laid out shows nothing and '
      'records nothing', (tester) async {
    // The key exists and no widget carries it — what a real anchor-wiring bug
    // looks like, and it takes the hasSize branch rather than the null-key
    // one.
    await tester.pumpWidget(
      host(engineWith([lesson]), anchorKey: GlobalKey(), mountAnchor: false),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    expect(ledger.offers[lesson.id], isNull);
    expect(ledger.statuses[lesson.id], isNull);
    expect(tester.takeException(), isNull);
  });

  group('re-offering', () {
    testWidgets('asks again when the counter it watches moves', (tester) async {
      final earned = GuidanceLesson(
        id: 'lesson_reader_chapters',
        surface: reader,
        tier: GuidanceTier.earned,
        copy: (context) => 'chapters copy',
        trigger: (context, progress) => progress.counter('chapters_read') >= 3,
      );
      final engine = engineWith([earned]);
      final progressed = ChangeNotifier();
      addTearDown(progressed.dispose);

      await tester.pumpWidget(host(engine, reofferOn: progressed));
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsNothing);

      tracker.counters['chapters_read'] = 3;
      progressed.notifyListeners();
      // The host asks after the frame the tick schedules, so the engine's
      // answer lands a frame later than the tick.
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();

      expect(find.text('chapters copy'), findsOneWidget);
      expect(ledger.offers[earned.id], 1);
    });

    testWidgets('two ticks in one breath still show it once', (tester) async {
      final progressed = ChangeNotifier();
      addTearDown(progressed.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), reofferOn: progressed),
      );
      progressed
        ..notifyListeners()
        ..notifyListeners();
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.offers[lesson.id], 1);
    });

    testWidgets('leaves a presentation that is already on screen alone', (
      tester,
    ) async {
      final progressed = ChangeNotifier();
      addTearDown(progressed.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), reofferOn: progressed),
      );
      await tester.pumpAndSettle();

      progressed.notifyListeners();
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.offers[lesson.id], 1);
    });

    testWidgets('stops listening once the host is gone', (tester) async {
      final progressed = ChangeNotifier();
      addTearDown(progressed.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), reofferOn: progressed),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());

      progressed.notifyListeners();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('follows the counter it is handed when the screen swaps it', (
      tester,
    ) async {
      final old = ChangeNotifier();
      addTearDown(old.dispose);
      final current = ChangeNotifier();
      addTearDown(current.dispose);
      ledger.statuses[lesson.id] = GuidanceLedgerStatus.shown;
      final engine = engineWith([lesson]);

      await tester.pumpWidget(host(engine, reofferOn: old));
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(engine, reofferOn: current));
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsNothing);

      // Something the engine would now say yes to.
      ledger.statuses.remove(lesson.id);

      old.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsNothing);

      current.notifyListeners();
      // A frame for the tick, a frame for the ask it defers.
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsOneWidget);
    });
  });

  group('re-arming', () {
    testWidgets('replaces it with a fresh offer after a reset', (tester) async {
      final engine = engineWith([lesson]);
      var shown = 0;

      await tester.pumpWidget(host(engine, onShown: (_) => shown++));
      await tester.pumpAndSettle();
      expect(shown, 1);

      await engine.showGuidanceAgain();
      await tester.pumpAndSettle();

      expect(shown, 2);
      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.offers[lesson.id], 1);
    });

    testWidgets('taking it down banks nothing', (tester) async {
      final engine = engineWith([lesson]);

      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();
      await engine.showGuidanceAgain();
      await tester.pumpAndSettle();

      // That it was replaced is the case above. This one is about the
      // ledger's other half: the product withdrew it, so nothing was
      // answered, and a lesson banked here would close one nobody read.
      expect(ledger.statuses[lesson.id], isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'an ask in flight when the reset lands does not answer for it',
      (tester) async {
        // Two lessons on the surface. Before the reset only the second is
        // offerable; after it, the first is — so which one lands says which
        // store the answer came from.
        final second = GuidanceLesson(
          id: 'lesson_reader_settings',
          surface: reader,
          tier: GuidanceTier.earned,
          copy: (context) => 'settings copy',
        );
        final gated = _GatedLedger()
          ..statuses[lesson.id] = GuidanceLedgerStatus.shown;
        ledger = gated;
        final engine = engineWith([lesson, second]);

        await tester.pumpWidget(host(engine));
        // Far enough for the first ask to reach the ledger and stop there.
        await tester.pump();

        await engine.showGuidanceAgain();
        gated.gate.complete();
        await tester.pumpAndSettle();

        expect(find.text('contents copy'), findsOneWidget);
        expect(find.text('settings copy'), findsNothing);
        expect(gated.offers, {lesson.id: 1});
      },
    );

    testWidgets('stops listening once the host is gone', (tester) async {
      final engine = engineWith([lesson]);

      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());

      await engine.showGuidanceAgain();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('follows the signal when the host is given a new engine', (
      tester,
    ) async {
      var shown = 0;
      final first = engineWith([lesson]);
      await tester.pumpWidget(host(first, onShown: (_) => shown++));
      await tester.pumpAndSettle();

      // A second engine over the same ledger, as a screen rebuilt with a
      // different engine would hand it.
      final second = engineWith([lesson]);
      await tester.pumpWidget(host(second, onShown: (_) => shown++));
      await tester.pumpAndSettle();

      // The old engine is no longer this host's business.
      await first.showGuidanceAgain();
      await tester.pumpAndSettle();
      expect(shown, 1);

      await second.showGuidanceAgain();
      await tester.pumpAndSettle();
      expect(shown, 2);
    });
  });

  group('it stands until it is answered', () {
    testWidgets('a pointer-down elsewhere leaves it standing', (tester) async {
      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(20, 560));
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.statuses[lesson.id], isNull);
    });

    testWidgets('it stands with no timer', (tester) async {
      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();

      // Four seconds was the donor's old read window; thirty more is well
      // past any clock a rewrite could have left behind.
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 30));

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.statuses[lesson.id], isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('anchor visibility', () {
    testWidgets('the surface going away while it stands banks the lesson', (
      tester,
    ) async {
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), anchorVisible: visible),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsOneWidget);

      visible.value = false;
      await tester.pumpAndSettle();

      // The same two outcomes the dismiss control produces: putting the
      // surface away is an answer, not an interruption.
      expect(find.byType(StubPresentation), findsNothing);
      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
    });

    testWidgets('the surface going away with nothing on screen does nothing', (
      tester,
    ) async {
      ledger.statuses[lesson.id] = GuidanceLedgerStatus.shown;
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), anchorVisible: visible),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsNothing);

      visible.value = false;
      await tester.pumpAndSettle();

      // Nothing was answered, so nothing was banked: the row this test preset
      // is the only one in the store.
      expect(ledger.shown, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('revealing the surface is not an answer', (tester) async {
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), anchorVisible: visible),
      );
      await tester.pumpAndSettle();

      visible.value = false;
      await tester.pumpAndSettle();
      visible.value = true;
      await tester.pumpAndSettle();

      // Down once, and nothing the reveal does puts a second one up.
      expect(find.byType(StubPresentation), findsNothing);
      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
      expect(ledger.offers[lesson.id], 1);
    });

    testWidgets('it stands through a rebuild with no anchorVisible', (
      tester,
    ) async {
      final engine = engineWith([lesson]);

      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.statuses[lesson.id], isNull);
    });

    testWidgets('stops listening once the host is gone', (tester) async {
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), anchorVisible: visible),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());

      visible.value = false;
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('follows the notifier it is handed when the screen swaps it', (
      tester,
    ) async {
      final old = ValueNotifier(true);
      addTearDown(old.dispose);
      final current = ValueNotifier(true);
      addTearDown(current.dispose);
      final engine = engineWith([lesson]);

      await tester.pumpWidget(host(engine, anchorVisible: old));
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(engine, anchorVisible: current));
      await tester.pumpAndSettle();

      old.value = false;
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsOneWidget);

      current.value = false;
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsNothing);
    });

    testWidgets('nothing is offered while the surface carrying its target is '
        'away', (tester) async {
      final visible = ValueNotifier(false);
      addTearDown(visible.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), anchorVisible: visible),
      );
      await tester.pumpAndSettle();

      // Not shown, and not asked: an offer here would point at controls the
      // user cannot see, and the ask itself is what files the misleading
      // `not earned yet` line.
      expect(find.byType(StubPresentation), findsNothing);
      expect(ledger.offers[lesson.id], isNull);
    });

    testWidgets('it arrives when the surface comes back', (tester) async {
      final chrome = ValueNotifier(false);
      addTearDown(chrome.dispose);

      await tester.pumpWidget(
        host(engineWith([lesson]), reofferOn: chrome, anchorVisible: chrome),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsNothing);

      chrome.value = true;
      // A frame for the tick, a frame for the ask it defers.
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.offers[lesson.id], 1);
    });
  });

  group('completed', () {
    testWidgets('using the taught feature while it stands banks the lesson', (
      tester,
    ) async {
      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();

      await tracker.recordFeatureUsed(toc);
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsNothing);
      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
      expect(ledger.shown[lesson.id], GuidanceTier.earned);
    });

    testWidgets('the taught feature used with nothing on screen banks '
        'nothing', (tester) async {
      ledger.statuses[lesson.id] = GuidanceLedgerStatus.shown;

      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsNothing);

      await tracker.recordFeatureUsed(toc);
      await tester.pumpAndSettle();

      expect(ledger.shown, isEmpty);
      expect(ledger.offers[lesson.id], isNull);
    });

    testWidgets('a feature the lesson does not teach leaves it standing', (
      tester,
    ) async {
      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();

      await tracker.recordFeatureUsed(
        const GuidanceFeature('collection_context_menu'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.statuses[lesson.id], isNull);
    });

    testWidgets('one whose record a re-arm withdrew completes nothing', (
      tester,
    ) async {
      // The window is held open for the whole pump, so it goes up and its
      // confirm is refused — the `_recorded` guard on the completion path.
      final gated = _GatedResetLedger();
      ledger = gated;
      final engine = engineWith([lesson]);
      final resetting = engine.showGuidanceAgain();

      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();
      expect(find.byType(StubPresentation), findsOneWidget);

      await tracker.recordFeatureUsed(toc);
      await tester.pumpAndSettle();

      expect(gated.statuses[lesson.id], isNull);

      gated.gate.complete();
      await resetting;
      await tester.pumpAndSettle();
    });
  });

  group('interrupted', () {
    testWidgets('a host disposed with one up banks nothing and leaves the '
        'lesson offerable', (tester) async {
      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 30));

      expect(ledger.statuses[lesson.id], isNull);
      expect(ledger.offers[lesson.id], 1);
      // A timer the host left behind fails the test here, which is the other
      // half of what dispose has to stop.
      expect(tester.takeException(), isNull);
    });

    testWidgets('the interrupted lesson is offered a second time, and that '
        'offer spends it however it ends', (tester) async {
      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());

      // The next launch: a new host and a new engine over the store the first
      // pair left behind.
      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.offers[lesson.id], 2);
      expect(ledger.statuses[lesson.id], GuidanceLedgerStatus.shown);
    });

    testWidgets('the same surface may offer again in the same launch', (
      tester,
    ) async {
      // One engine across both mounts, unlike the case above: what this
      // asserts on is the two-offer cap counting across a remount on one
      // engine.
      final engine = engineWith([lesson]);

      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.offers[lesson.id], 2);
    });

    testWidgets('a banked lesson lets the next one on the surface arrive', (
      tester,
    ) async {
      // Two lessons, because one cannot tell the difference: with a
      // single-entry catalog the banked lesson's own closed row keeps the
      // screen empty on its own, whatever the surface allows.
      final second = GuidanceLesson(
        id: 'lesson_reader_settings',
        surface: reader,
        tier: GuidanceTier.earned,
        copy: (context) => 'settings copy',
        teaches: const GuidanceFeature('reader_settings'),
      );
      final engine = engineWith([lesson, second]);

      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(StubPresentation.dismissKey));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(host(engine));
      await tester.pumpAndSettle();

      expect(find.text('settings copy'), findsOneWidget);
      expect(ledger.offers[second.id], 1);
    });
  });

  group('onCleared', () {
    testWidgets('fires once when the user closes it', (tester) async {
      var cleared = 0;

      await tester.pumpWidget(
        host(engineWith([lesson]), onCleared: () => cleared++),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(StubPresentation.dismissKey));
      await tester.pumpAndSettle();

      expect(cleared, 1);
    });

    testWidgets('fires once when the taught feature is used', (tester) async {
      var cleared = 0;

      await tester.pumpWidget(
        host(engineWith([lesson]), onCleared: () => cleared++),
      );
      await tester.pumpAndSettle();

      await tracker.recordFeatureUsed(toc);
      await tester.pumpAndSettle();

      expect(cleared, 1);
    });

    testWidgets('fires once when a re-arm withdraws it', (tester) async {
      var cleared = 0;
      final engine = engineWith([lesson]);

      await tester.pumpWidget(host(engine, onCleared: () => cleared++));
      await tester.pumpAndSettle();

      await engine.showGuidanceAgain();
      await tester.pumpAndSettle();

      // Once for the withdrawn presentation; the replacement is still
      // standing.
      expect(cleared, 1);
    });

    testWidgets('fires once when the host is disposed with one up', (
      tester,
    ) async {
      var cleared = 0;

      await tester.pumpWidget(
        host(engineWith([lesson]), onCleared: () => cleared++),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());

      expect(cleared, 1);
    });

    testWidgets('stays silent when nothing was ever shown', (tester) async {
      ledger.statuses[lesson.id] = GuidanceLedgerStatus.shown;
      var cleared = 0;

      await tester.pumpWidget(
        host(engineWith([lesson]), onCleared: () => cleared++),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());

      expect(cleared, 0);
    });
  });

  group('two surfaces in one launch', () {
    testWidgets("the collection's lesson does not cost the reader its own", (
      tester,
    ) async {
      final collectionLesson = GuidanceLesson(
        id: 'lesson_collection_long_press',
        surface: collection,
        tier: GuidanceTier.earned,
        copy: (context) => 'collection copy',
      );
      final engine = engineWith([lesson, collectionLesson]);
      final readerMounted = ValueNotifier(false);
      addTearDown(readerMounted.dispose);
      final collectionAnchor = GlobalKey();
      final readerAnchor = GlobalKey();

      // Staggered, never mounted in the same frame: it is an app's own
      // shape — the shelf is up at launch, the reader is a route pushed
      // later.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const SizedBox.expand(child: ColoredBox(color: Colors.white)),
                Positioned(
                  top: 0,
                  left: 0,
                  child: SizedBox(key: collectionAnchor, width: 40, height: 40),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: SizedBox(key: readerAnchor, width: 40, height: 40),
                ),
                GuidanceHost(
                  engine: engine,
                  surface: collection,
                  presenter: presenter,
                  anchorFor: (lesson) => collectionAnchor,
                ),
                ValueListenableBuilder(
                  valueListenable: readerMounted,
                  builder: (context, visible, _) => visible
                      ? GuidanceHost(
                          engine: engine,
                          surface: reader,
                          presenter: presenter,
                          anchorFor: (lesson) => readerAnchor,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('collection copy'), findsOneWidget);

      readerMounted.value = true;
      await tester.pumpAndSettle();

      expect(find.text('contents copy'), findsOneWidget);
    });
  });

  testWidgets('re-aims when the window resizes', (tester) async {
    final anchorKey = GlobalKey();
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(host(engineWith([lesson]), anchorKey: anchorKey));
    await tester.pumpAndSettle();
    expect(find.byType(StubPresentation), findsOneWidget);

    // The anchor is pinned to the trailing edge, so a narrower window moves
    // it.
    tester.view.physicalSize = const Size(900, 1600);
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsOneWidget);
    expect(presenter.last?.target, tester.getRect(find.byKey(anchorKey)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('resolves the target through a scale between it and the box', (
    tester,
  ) async {
    final anchorKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            const SizedBox.expand(),
            Positioned(
              top: 100,
              left: 100,
              // What a dialog route's scale transition puts between a host
              // and the control a lesson points at.
              child: Transform.scale(
                scale: 0.5,
                child: SizedBox(key: anchorKey, width: 40, height: 40),
              ),
            ),
            GuidanceHost(
              engine: engineWith([lesson]),
              surface: reader,
              presenter: presenter,
              anchorFor: (lesson) => anchorKey,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    // This host owns the window, so its box coordinates are the window's and
    // the target is the anchor's painted rect: 20 pt across, not the 40 pt
    // the anchor's own size reports under a scale.
    expect(presenter.last?.target, tester.getRect(find.byKey(anchorKey)));
  });

  testWidgets('a ledger that throws costs the screen nothing', (tester) async {
    ledger = _BrokenLedger();

    await tester.pumpWidget(host(engineWith([lesson])));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    expect(tester.takeException(), isNull);
    expect(ledger.offers, isEmpty);
  });

  group('obstructions', () {
    testWidgets('a host in a box shorter than the window reserves nothing', (
      tester,
    ) async {
      const dockHeight = 120.0;
      final anchorKey = GlobalKey();
      // The shape of a home screen: the host's Stack is inside an Expanded,
      // with a docked bar as its Column sibling.
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    const SizedBox.expand(),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: SizedBox(key: anchorKey, width: 40, height: 40),
                    ),
                    GuidanceHost(
                      engine: engineWith([lesson]),
                      surface: reader,
                      presenter: presenter,
                      anchorFor: (lesson) => anchorKey,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: dockHeight),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The band the presentation may use is this host's own box, which
      // already ends above the bar. Reserving the bar again would push the
      // note a second bar's height up the screen.
      expect(presenter.last?.obstructions, EdgeInsets.zero);
    });

    testWidgets('the caller\'s value is a floor, never a ceiling', (
      tester,
    ) async {
      final anchorKey = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              const SizedBox.expand(),
              Positioned(
                top: 0,
                right: 0,
                child: SizedBox(key: anchorKey, width: 40, height: 40),
              ),
              GuidanceHost(
                engine: engineWith([lesson]),
                surface: reader,
                presenter: presenter,
                anchorFor: (lesson) => anchorKey,
                obstructions: const EdgeInsets.only(top: 44, bottom: 34),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The host owns the whole window here, so its own measurement is zero
      // on every edge and the declared insets stand.
      expect(
        presenter.last?.obstructions,
        const EdgeInsets.only(top: 44, bottom: 34),
      );
    });

    testWidgets('re-measures when docked content appears over it', (
      tester,
    ) async {
      const dockHeight = 120.0;
      final anchorKey = GlobalKey();
      // A process-wide singleton: a height left behind leaks into the next
      // test.
      addTearDown(() => CarinaBottomDock.instance.value = 0);

      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              const SizedBox.expand(),
              Positioned(
                bottom: 0,
                right: 0,
                child: SizedBox(key: anchorKey, width: 40, height: 40),
              ),
              GuidanceHost(
                engine: engineWith([lesson]),
                surface: reader,
                presenter: presenter,
                anchorFor: (lesson) => anchorKey,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(presenter.last?.obstructions.bottom, 0);

      // What a mini-player's bar does while it mounts over a host that owns
      // the window: it publishes its height, and no window metric moves.
      CarinaBottomDock.instance.value = dockHeight;
      await tester.pumpAndSettle();

      expect(presenter.last?.obstructions.bottom, dockHeight);
    });

    testWidgets('the bottom edge takes the largest claim, never their sum', (
      tester,
    ) async {
      const dockHeight = 120.0;
      final anchorKey = GlobalKey();
      addTearDown(() => CarinaBottomDock.instance.value = 0);
      CarinaBottomDock.instance.value = dockHeight;

      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              const SizedBox.expand(),
              Positioned(
                top: 0,
                right: 0,
                child: SizedBox(key: anchorKey, width: 40, height: 40),
              ),
              GuidanceHost(
                engine: engineWith([lesson]),
                surface: reader,
                presenter: presenter,
                anchorFor: (lesson) => anchorKey,
                obstructions: const EdgeInsets.only(bottom: 34),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The dock's height is measured from the window's bottom and already
      // spans the system inset the docked surface paints through. Adding them
      // would double-count that inset and leave a nav-bar-sized gap.
      expect(presenter.last?.obstructions.bottom, dockHeight);
    });

    testWidgets('a dock reserves only the part of it that reaches the box', (
      tester,
    ) async {
      const dockHeight = 120.0;
      const barHeight = 40.0;
      final anchorKey = GlobalKey();
      addTearDown(() => CarinaBottomDock.instance.value = 0);
      CarinaBottomDock.instance.value = dockHeight;

      // A dock taller than the gap below the host's box: the only shape in
      // which the max and the reduction are both load-bearing.
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    const SizedBox.expand(),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: SizedBox(key: anchorKey, width: 40, height: 40),
                    ),
                    GuidanceHost(
                      engine: engineWith([lesson]),
                      surface: reader,
                      presenter: presenter,
                      anchorFor: (lesson) => anchorKey,
                      obstructions: const EdgeInsets.only(bottom: 34),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: barHeight),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Largest claim first, then reduced by the gap: the dock's 120 is
      // measured from the window's bottom, and this box already ends 40
      // above it, so 80 of the dock reaches the box. Summing the two claims
      // before reducing them would reserve 114 instead.
      expect(presenter.last?.obstructions.bottom, dockHeight - barHeight);
    });

    testWidgets('a box grown with no window event re-measures', (tester) async {
      const statusBar = 44.0;
      final anchorKey = GlobalKey();
      final sheet = DraggableScrollableController();
      addTearDown(sheet.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: DraggableScrollableSheet(
            controller: sheet,
            initialChildSize: 0.85,
            minChildSize: 0.4,
            maxChildSize: 1,
            builder: (context, scrollController) => Stack(
              children: [
                ListView(controller: scrollController),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: SizedBox(key: anchorKey, width: 40, height: 40),
                ),
                GuidanceHost(
                  engine: engineWith([lesson]),
                  surface: reader,
                  presenter: presenter,
                  anchorFor: (lesson) => anchorKey,
                  obstructions: const EdgeInsets.only(top: statusBar),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 15 % of the window stands between the status bar and this box, so no
      // part of the bar reaches it.
      expect(presenter.last?.obstructions.top, 0);

      sheet.jumpTo(1);
      await tester.pumpAndSettle();

      // The box now starts at the window's own top edge, so the whole bar
      // reaches it — and nothing fired a window metric or a dock change to
      // announce the move.
      expect(presenter.last?.obstructions.top, statusBar);
    });
  });

  testWidgets('an inhibitor active on mount keeps the screen empty', (
    tester,
  ) async {
    final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;

    await tester.pumpWidget(host(engineWith([lesson], inhibitors: [audio])));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    expect(ledger.offers[lesson.id], isNull);
  });

  testWidgets('a lesson refused for an inhibitor is offered when it lapses', (
    tester,
  ) async {
    final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;
    addTearDown(audio.dispose);

    await tester.pumpWidget(host(engineWith([lesson], inhibitors: [audio])));
    await tester.pumpAndSettle();

    expect(find.byType(StubPresentation), findsNothing);
    expect(ledger.offers[lesson.id], isNull);

    audio
      ..isActive = false
      ..notify();
    await tester.pumpAndSettle();

    // No remount, no re-arm and no counter moved: the reason not to teach
    // going quiet is the whole trigger.
    expect(find.byType(StubPresentation), findsOneWidget);
    expect(ledger.offers[lesson.id], 1);
  });

  testWidgets('a lapse that leaves another inhibitor active asks nothing', (
    tester,
  ) async {
    final counting = _CountingTracker();
    tracker = counting;
    final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;
    final speech = FakeGuidanceInhibitor('tts_playing')..isActive = true;
    addTearDown(audio.dispose);
    addTearDown(speech.dispose);

    await tester.pumpWidget(
      host(engineWith([lesson], inhibitors: [audio, speech])),
    );
    await tester.pumpAndSettle();
    final asked = counting.asks;

    audio
      ..isActive = false
      ..notify();
    await tester.pumpAndSettle();

    // Speech is still talking, so nothing has changed about whether this
    // host may teach, and the engine is not asked a question whose answer
    // it already gave.
    expect(counting.asks, asked);
    expect(find.byType(StubPresentation), findsNothing);
  });

  testWidgets('a tick that leaves the inhibitor active asks nothing', (
    tester,
  ) async {
    final counting = _CountingTracker();
    tracker = counting;
    final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;
    addTearDown(audio.dispose);

    await tester.pumpWidget(host(engineWith([lesson], inhibitors: [audio])));
    await tester.pumpAndSettle();
    final asked = counting.asks;

    // The position-update case: a playing session ticks several times a
    // second and says nothing new. An ask per tick would be a store
    // round-trip and a forced frame per tick, on every mounted host, for as
    // long as audio runs.
    audio
      ..notify()
      ..notify();
    await tester.pumpAndSettle();

    expect(counting.asks, asked);
    expect(find.byType(StubPresentation), findsNothing);
  });

  group('the offer waits for a measured frame', () {
    testWidgets('a presentation that paints nothing records no offer', (
      tester,
    ) async {
      presenter = RecordingPresenter(paints: false);
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      var cleared = 0;

      await tester.pumpWidget(
        host(
          engineWith([lesson]),
          anchorVisible: visible,
          onCleared: () => cleared++,
        ),
      );
      await tester.pumpAndSettle();

      // Nothing the user could have read reached the screen, so the lesson
      // is still available.
      expect(ledger.offers[lesson.id], isNull);

      // The deliberate-dismissal exit, arriving as the surface going away.
      visible.value = false;
      await tester.pumpAndSettle();

      // The bug this gate exists for: that exit used to bank a lesson
      // nobody ever saw.
      expect(ledger.statuses[lesson.id], isNull);
      // Still exactly one clear, so a caller holding its chrome off
      // `onShown` is released.
      expect(cleared, 1);
    });

    testWidgets('a presentation that paints records the offer exactly once', (
      tester,
    ) async {
      await tester.pumpWidget(host(engineWith([lesson])));

      // Mounted but not yet measured: the engine has answered and the host
      // has called `setState`, and no frame has carried the presentation.
      expect(ledger.offers[lesson.id], isNull);

      await tester.pumpAndSettle();

      expect(find.byType(StubPresentation), findsOneWidget);
      expect(ledger.offers[lesson.id], 1);

      // Later frames measure the same box and must not count it twice.
      await tester.pump();
      expect(ledger.offers[lesson.id], 1);
    });

    testWidgets('a presentation pushed outside the window records no offer', (
      tester,
    ) async {
      presenter = RecordingPresenter(offScreen: true);

      await tester.pumpWidget(host(engineWith([lesson])));
      await tester.pumpAndSettle();

      expect(ledger.offers[lesson.id], isNull);
      expect(ledger.statuses[lesson.id], isNull);
    });

    testWidgets('a re-arm landing before the measured frame records nothing', (
      tester,
    ) async {
      final counting = _CountingLedger();
      ledger = counting;
      final engine = engineWith([lesson]);
      var cleared = 0;

      await tester.pumpWidget(host(engine, onCleared: () => cleared++));
      // No pump in between: the presentation is up and the frame that would
      // measure it has not run.
      await engine.showGuidanceAgain();
      await tester.pumpAndSettle();

      // One write, and it belongs to the presentation the re-arm put up:
      // the withdrawn one never reached a frame.
      expect(counting.offerWrites, 1);
      expect(counting.offers[lesson.id], 1);
      // The withdrawn presentation cleared once, and the refusal cleared
      // nothing it does not own.
      expect(cleared, 1);
      expect(find.byType(StubPresentation), findsOneWidget);
    });
  });

  group('a host whose own box is not the window', () {
    /// Pumps the host the way the phone mounts the catalog: inside a 0.85
    /// sheet, whose content box starts 15 % of the window down. The shipped
    /// note presenter, because where the card landed is the whole point.
    Future<void> pumpSheetHost(
      WidgetTester tester,
      GuidanceEngine engine, {
      required GlobalKey anchorKey,
      bool settle = true,
    }) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => CarinaBottomSheet.show<void>(
                    context: context,
                    initialChildSize: 0.85,
                    builder: (scrollController) => Stack(
                      children: [
                        CarinaBottomSheet(
                          // The anchor where the catalog puts it: the sheet's
                          // own title row.
                          titleWidget: SizedBox(
                            key: anchorKey,
                            width: 120,
                            height: 32,
                          ),
                          content: ListView(controller: scrollController),
                        ),
                        GuidanceHost(
                          engine: engine,
                          surface: reader,
                          anchorFor: (_) => anchorKey,
                          obstructions: MediaQuery.paddingOf(context),
                        ),
                      ],
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      if (settle) {
        await tester.pumpAndSettle();
        return;
      }
      // Part way through the sheet's 250 ms entrance: the lesson has been
      // asked for and laid out, and the box carrying it is still on its way
      // up.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump(const Duration(milliseconds: 80));
    }

    testWidgets('paints a card inside the window and records the offer', (
      tester,
    ) async {
      final anchorKey = GlobalKey();
      await pumpSheetHost(tester, engineWith([lesson]), anchorKey: anchorKey);

      final hostBox = tester.renderObject<RenderBox>(find.byType(GuidanceHost));
      final hostRect = hostBox.localToGlobal(Offset.zero) & hostBox.size;
      final card = tester.renderObject<RenderBox>(
        find.byKey(GuidanceNote.cardKey),
      );
      final rect = card.localToGlobal(Offset.zero) & card.size;

      expect(rect.isEmpty, isFalse, reason: 'the card measured nothing');
      expect(
        rect.overlaps(Offset.zero & const Size(393, 852)),
        isTrue,
        reason: 'the card landed outside the window',
      );
      // Where it belongs, not merely somewhere on screen: inside the sheet
      // and under the title it points at. Placed against the window instead,
      // it clears the window's top obstruction by starting at the sheet's own
      // first pixel — on screen, and pointing at nothing.
      expect(hostRect.contains(rect.topLeft), isTrue);
      expect(hostRect.contains(rect.bottomRight), isTrue);
      expect(
        rect.top,
        greaterThan(tester.getRect(find.byKey(anchorKey)).bottom),
      );
      // The offer row, written only after `_reachedAFrame()` said yes: this
      // is the `tip_offered_` key the device log never got.
      expect(ledger.offers[lesson.id], 1);

      await tester.tap(find.byKey(GuidanceNote.dismissKey));
      await tester.pumpAndSettle();

      // And the `tip_shown_` key, which the banking exit can only write for
      // a lesson the host counted as offered.
      expect(ledger.shown[lesson.id], GuidanceTier.earned);
    });

    testWidgets('places the card inside the box while the sheet slides in', (
      tester,
    ) async {
      final anchorKey = GlobalKey();
      await pumpSheetHost(
        tester,
        engineWith([lesson]),
        anchorKey: anchorKey,
        settle: false,
      );

      final hostBox = tester.renderObject<RenderBox>(find.byType(GuidanceHost));
      final hostRect = hostBox.localToGlobal(Offset.zero) & hostBox.size;
      final card = tester.renderObject<RenderBox>(
        find.byKey(GuidanceNote.cardKey),
      );
      final rect = card.localToGlobal(Offset.zero) & card.size;

      // Still on its way up: the box hangs past the window's bottom edge,
      // which is the case box-relative geometry exists for.
      expect(hostRect.bottom, greaterThan(852));
      expect(hostRect.contains(rect.topLeft), isTrue);
      expect(hostRect.contains(rect.bottomRight), isTrue);
      expect(
        rect.top,
        greaterThan(tester.getRect(find.byKey(anchorKey)).bottom),
      );

      await tester.pumpAndSettle();
    });
  });
}

/// A ledger whose reads can be held open, so a test can land a reset while
/// the engine is still answering.
class _GatedLedger extends FakeGuidanceLedger {
  final gate = Completer<void>();

  @override
  Future<GuidanceLedgerStatus> statusFor(String lessonId) async {
    // Read now, answer later — a real store resolves the query against the
    // rows it held when the query started, not the ones it holds when the
    // answer arrives.
    final status = statuses[lessonId] ?? GuidanceLedgerStatus.fresh;
    if (!gate.isCompleted) await gate.future;
    return status;
  }
}

/// A ledger that cannot answer at all.
class _BrokenLedger extends FakeGuidanceLedger {
  @override
  Future<GuidanceLedgerStatus> statusFor(String lessonId) async =>
      throw StateError('the store is gone');
}

/// A ledger whose reset can be held open, so a test can keep the re-arm
/// window open across a whole pump.
class _GatedResetLedger extends FakeGuidanceLedger {
  final gate = Completer<void>();

  @override
  Future<void> reset() async {
    await gate.future;
    await super.reset();
  }
}

/// A ledger that remembers how many offer writes reached it, across the
/// resets that clear the rows themselves.
class _CountingLedger extends FakeGuidanceLedger {
  /// How many times [markOffered] was called in this test, ever.
  int offerWrites = 0;

  @override
  Future<int> markOffered(GuidanceLesson lesson, {required int offerCap}) {
    offerWrites++;
    return super.markOffered(lesson, offerCap: offerCap);
  }
}

/// A tracker that counts the asks reaching it: [GuidanceEngine.candidateFor]
/// reads a snapshot before it decides anything, so one snapshot is one ask.
class _CountingTracker extends FakeGuidanceProgressTracker {
  /// How many times the engine has been asked for a candidate.
  int asks = 0;

  @override
  Future<GuidanceProgress> snapshot() {
    asks++;
    return super.snapshot();
  }
}
