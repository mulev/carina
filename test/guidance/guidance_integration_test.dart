// New. The phase's central claim, asserted rather than described: one engine
// decides, two renderers draw, and the ledger cannot tell which one the user
// was looking at.
//
// Everything here is real — the real ledger and the real tracker over mock
// store values, the real engine, the real host and both shipped presenters.
// The seams the other suites fake are exactly what this one is about.
import 'package:carina/design_system.dart';
import 'package:carina/guidance.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_guidance_inhibitor.dart';

/// An app-level reason not to teach, switchable from a test.
class _SyncInhibitor implements GuidanceInhibitor {
  bool active = false;

  @override
  String get reason => 'sync_running';

  @override
  bool get isActive => active;

  /// A sync either runs for the whole launch or does not start: this answer
  /// never moves on its own, which is the null arm of the contract.
  @override
  Listenable? get changes => null;
}

/// A presenter that mounts and paints nothing — the shape a surface whose
/// layer tree swallows the presentation produces.
class _BlankPresenter implements GuidancePresenter {
  @override
  Widget build(BuildContext context, GuidancePresentation presentation) =>
      SizedBox.shrink(key: presentation.paintedKey);
}

void main() {
  setUpAll(CarinaLogger.enableTestMode);

  const collection = GuidanceSurface('collection', earnedCap: 1);
  const filters = GuidanceFeature('collection_filters');
  const copy = 'Filter the shelf from here.';

  // Gated on a counter written with `set`: it is current state, not
  // behaviour, so a re-arm keeps it. A lesson gated on an incremented counter
  // could never be offered twice, which is the asymmetry the tracker exists
  // to hold.
  final lesson = GuidanceLesson(
    id: 'lesson_collection_filters',
    surface: collection,
    tier: GuidanceTier.earned,
    copy: (context) => copy,
    teaches: filters,
    trigger: (context, progress) => progress.counter('shelf_size') >= 3,
  );

  late GuidanceLedger ledger;
  late GuidanceProgressTracker tracker;
  late GlobalKey anchorKey;
  late GlobalKey secondAnchorKey;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ledger = GuidanceLedger();
    tracker = GuidanceProgressTracker();
    anchorKey = GlobalKey(debugLabel: 'filters');
    secondAnchorKey = GlobalKey(debugLabel: 'sort');
  });

  GuidanceEngine engineWith({List<GuidanceInhibitor> inhibitors = const []}) =>
      GuidanceEngine(
        ledger: ledger,
        tracker: tracker,
        catalog: [lesson],
        earnedBudget: 1,
        inhibitors: inhibitors,
      );

  Widget app({
    required GuidanceEngine engine,
    required GuidancePresenter presenter,
    Listenable? reofferOn,
  }) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(
      body: Stack(
        children: [
          const SizedBox.expand(child: ColoredBox(color: Colors.white)),
          Positioned(
            left: 40,
            top: 300,
            child: SizedBox(key: anchorKey, width: 44, height: 44),
          ),
          Positioned(
            left: 140,
            top: 300,
            child: SizedBox(key: secondAnchorKey, width: 44, height: 44),
          ),
          GuidanceHost(
            engine: engine,
            surface: collection,
            presenter: presenter,
            anchorFor: (lesson) => anchorKey,
            reofferOn: reofferOn,
          ),
        ],
      ),
    ),
  );

  // What this app's one lesson expands to when a spotlight draws it. The
  // sentences are the app's either way: `copy` is the same string the note
  // renders, which is how the two renderers stay comparable here.
  List<SpotlightStep> twoSteps(GuidanceLesson lesson) => [
    SpotlightStep(
      targetKey: anchorKey,
      annotationText: copy,
      arrowDirection: SpotlightArrowDirection.up,
    ),
    SpotlightStep(
      targetKey: secondAnchorKey,
      annotationText: 'And sort it from here.',
      arrowDirection: SpotlightArrowDirection.up,
    ),
  ];

  testWidgets('a note earns its place, is read, and is not offered twice', (
    tester,
  ) async {
    final earned = ChangeNotifier();
    addTearDown(earned.dispose);
    final engine = engineWith();

    await tester.pumpWidget(
      app(
        engine: engine,
        presenter: const InlineNotePresenter(),
        reofferOn: earned,
      ),
    );
    await tester.pumpAndSettle();

    // Two items on the shelf: the lesson is not earned yet, so nothing is
    // shown and nothing is spent.
    expect(find.byType(GuidanceNote), findsNothing);
    expect(await ledger.offerCount(lesson.id), 0);

    await tracker.set('shelf_size', 3);
    earned.notifyListeners();
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsOneWidget);
    expect(find.text(copy), findsOneWidget);
    expect(await ledger.offerCount(lesson.id), 1);
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.fresh);

    await tester.tap(find.byKey(GuidanceNote.dismissKey));
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsNothing);
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.shown);

    // A second visit to the same screen: the lesson is closed, so the screen
    // is the user's again.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(engine: engine, presenter: const InlineNotePresenter()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsNothing);
  });

  testWidgets('a spotlight closes the same lesson the note would have', (
    tester,
  ) async {
    await tracker.set('shelf_size', 3);
    final engine = engineWith();

    await tester.pumpWidget(
      app(
        engine: engine,
        presenter: SpotlightPresenter(stepsFor: twoSteps),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceSpotlight), findsOneWidget);
    expect(find.text(copy), findsOneWidget);
    expect(await ledger.offerCount(lesson.id), 1);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('And sort it from here.'), findsOneWidget);
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.fresh);

    // Past the last step: the user walked the whole sequence.
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceSpotlight), findsNothing);
    // The same row the note's dismissal wrote. One engine, two renderers, one
    // outcome.
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.shown);
  });

  testWidgets('leaving a spotlight spends the lesson too', (tester) async {
    await tracker.set('shelf_size', 3);

    await tester.pumpWidget(
      app(
        engine: engineWith(),
        presenter: SpotlightPresenter(stepsFor: twoSteps),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceSpotlight), findsNothing);
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.shown);
  });

  testWidgets('show guidance again takes the note down and offers it anew', (
    tester,
  ) async {
    await tracker.set('shelf_size', 3);
    await tracker.increment('screens_opened', by: 4);
    final engine = engineWith();

    await tester.pumpWidget(
      app(engine: engine, presenter: const InlineNotePresenter()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GuidanceNote), findsOneWidget);

    await engine.showGuidanceAgain();
    await tester.pumpAndSettle();

    // Both stores are clear: nothing was banked for the presentation the
    // re-arm withdrew, and the behaviour counter is gone.
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.fresh);
    final progress = await tracker.snapshot();
    expect(progress.counter('screens_opened'), 0);
    // Kept, because it is state rather than behaviour — and without it the
    // lesson could never be earned again.
    expect(progress.counter('shelf_size'), 3);

    // The host that was already on screen asked again on the rearmed signal.
    expect(find.byType(GuidanceNote), findsOneWidget);
    expect(await ledger.offerCount(lesson.id), 1);
  });

  testWidgets('an app-level inhibitor stops the ask reaching the screen', (
    tester,
  ) async {
    await tracker.set('shelf_size', 3);
    final sync = _SyncInhibitor()..active = true;
    final engine = engineWith(inhibitors: [sync]);

    await tester.pumpWidget(
      app(engine: engine, presenter: const InlineNotePresenter()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsNothing);
    expect(await ledger.offerCount(lesson.id), 0);
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.fresh);

    final refusal = await engine.reasonToRefuse(
      lesson,
      const GuidanceContext(),
    );
    expect(refusal?.reason, 'sync_running');
  });

  testWidgets('a refused lesson is offered when the inhibitor lapses', (
    tester,
  ) async {
    await tracker.set('shelf_size', 3);
    final audio = FakeGuidanceInhibitor('audio_playing')..isActive = true;
    addTearDown(audio.dispose);
    final engine = engineWith(inhibitors: [audio]);

    await tester.pumpWidget(
      app(engine: engine, presenter: const InlineNotePresenter()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsNothing);
    expect(await ledger.offerCount(lesson.id), 0);

    // The reason not to teach goes away and says so. Nothing else moves: the
    // screen is not rebuilt, the engine is not re-armed, no counter is
    // written — which is the shape of the defect this proves fixed.
    audio
      ..isActive = false
      ..notify();
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsOneWidget);
    expect(find.text(copy), findsOneWidget);
    expect(await ledger.offerCount(lesson.id), 1);
  });

  testWidgets('a presenter that paints nothing spends no lesson', (
    tester,
  ) async {
    await tracker.set('shelf_size', 3);
    final engine = engineWith();

    await tester.pumpWidget(app(engine: engine, presenter: _BlankPresenter()));
    await tester.pumpAndSettle();

    // The whole cycle ran — candidate resolved, presentation mounted, frame
    // produced, presentation withdrawn — and the store holds nothing.
    expect(await ledger.offerCount(lesson.id), 0);
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.fresh);

    // So the lesson is still the surface's candidate on the next ask.
    final again = await engine.candidateFor(
      collection,
      context: const GuidanceContext(),
    );
    expect(again, lesson);
  });

  testWidgets('a lesson on a sheet-hosted surface banks its row too', (
    tester,
  ) async {
    await tracker.set('shelf_size', 3);
    final engine = engineWith();

    // The shape a phone uses for a surface that is not a route: the host and
    // the control it points at both live inside a sheet, so the host's box
    // starts 15 % of the window down and slides in from below it.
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
                        title: 'Shelf',
                        content: ListView(
                          controller: scrollController,
                          children: [
                            TextButton(
                              key: anchorKey,
                              onPressed: () =>
                                  tracker.recordFeatureUsed(filters),
                              child: const Text('Filters'),
                            ),
                          ],
                        ),
                      ),
                      GuidanceHost(
                        engine: engine,
                        surface: collection,
                        anchorFor: (lesson) => anchorKey,
                      ),
                    ],
                  ),
                ),
                child: const Text('open the shelf'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open the shelf'));
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsOneWidget);
    expect(find.text(copy), findsOneWidget);
    expect(await ledger.offerCount(lesson.id), 1);

    // The completion exit: the control the note points at, used while it
    // stands.
    await tester.tap(find.byKey(anchorKey));
    await tester.pumpAndSettle();

    expect(find.byType(GuidanceNote), findsNothing);
    expect(await ledger.statusFor(lesson.id), GuidanceLedgerStatus.shown);
  });
}
