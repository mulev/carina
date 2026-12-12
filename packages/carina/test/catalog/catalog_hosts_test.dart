// Ported from fablum's opds_catalog_hosts_test.dart, opds_catalog_page_test
// and opds_catalog_sheet_test: the two hosts put the same session under two
// frames, and neither owns any catalog state.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:carina/guidance.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../guidance/fake_guidance_ledger.dart';
import '../guidance/fake_guidance_progress_tracker.dart';
import '../guidance/recording_presenter.dart';
import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);

  const front = 'https://source.test/front';
  const popular = 'https://source.test/popular';

  FakeCatalogSource openSource({bool withSearch = false}) => FakeCatalogSource()
    ..capabilities = CatalogCapabilities(
      sourceDialect: 'test',
      searchTemplate: withSearch
          ? 'https://source.test/search?q={searchTerms}'
          : null,
    )
    ..feeds[front] = catalogFeed(
      title: 'A source',
      entries: [
        catalogEntry(
          id: 'popular',
          title: 'Popular',
          links: [catalogNavigationLink(href: popular)],
        ),
      ],
    )
    ..feeds[popular] = catalogFeed(
      title: 'Popular',
      entries: [
        catalogEntry(
          id: '1',
          title: 'Item 1',
          links: [catalogLink(href: '/1.epub')],
        ),
      ],
    );

  CatalogBrowseSpec specFor(FakeCatalogSource source) =>
      browseSpec(source: source, controllers: controllersFor());

  group('the page host', () {
    testWidgets('mounts the session under an app bar', (tester) async {
      await pumpChrome(tester, CatalogPage(spec: specFor(openSource())));
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(CatalogView), findsOneWidget);
      expect(find.text('A source'), findsOneWidget);
    });

    testWidgets('offers no search control where the source has none', (
      tester,
    ) async {
      await pumpChrome(tester, CatalogPage(spec: specFor(openSource())));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.search), findsNothing);
    });

    testWidgets('a source with a search service is searched from the level', (
      tester,
    ) async {
      await pumpChrome(
        tester,
        CatalogPage(spec: specFor(openSource(withSearch: true))),
      );
      await tester.pumpAndSettle();

      // The front page draws its own field, so the header offers none.
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.search), findsNothing);
    });

    testWidgets('the chevron is drawn only where a switch is possible', (
      tester,
    ) async {
      await pumpChrome(
        tester,
        CatalogPage(spec: specFor(openSource()), onSwitchSource: (_) {}),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });
  });

  group('the sheet host', () {
    testWidgets('mounts the session inside sheet chrome', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await pumpChrome(
        tester,
        CatalogSheet(spec: specFor(openSource()), scrollController: controller),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CatalogView), findsOneWidget);
      expect(find.text('A source'), findsOneWidget);
    });

    testWidgets('show raises it as a route', (tester) async {
      late BuildContext context;
      await pumpChrome(
        tester,
        Builder(
          builder: (inner) {
            context = inner;
            return const SizedBox.expand();
          },
        ),
      );

      unawaited(
        CatalogSheet.show(context: context, spec: specFor(openSource())),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CatalogSheet), findsOneWidget);
    });
  });

  // The catalog's name is what a one-time note points at, and the key that
  // finds it is the host's: carina reserves one of its own only where the
  // host reserved none.
  group('the anchor a host reserves', () {
    testWidgets('guidance finds the source name the host reserved', (
      tester,
    ) async {
      const surface = GuidanceSurface('catalog', earnedCap: 1);
      final anchorKey = GlobalKey(debugLabel: 'source name');
      final presenter = RecordingPresenter();

      await pumpChrome(
        tester,
        Stack(
          fit: StackFit.expand,
          children: [
            CatalogPage(
              // The saved name and the name the source answers with are the
              // same here: the host measures the box when it offers, so a
              // rename mid-load would move the edge this case reads.
              spec: browseSpec(
                source: openSource(),
                controllers: controllersFor(),
                initialTitle: 'A source',
              ),
              anchorKey: anchorKey,
              onSwitchSource: (_) {},
            ),
            GuidanceHost(
              engine: GuidanceEngine(
                ledger: FakeGuidanceLedger(),
                tracker: FakeGuidanceProgressTracker(),
                catalog: [
                  GuidanceLesson(
                    id: 'lesson_catalog_switcher',
                    surface: surface,
                    tier: GuidanceTier.earned,
                    copy: (context) => 'Switch between your catalogs here.',
                  ),
                ],
                earnedBudget: 1,
              ),
              surface: surface,
              presenter: presenter,
              anchorFor: (_) => anchorKey,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Measured through the host, not read off the key: what the lesson
      // points at is the box the name occupies.
      expect(presenter.last?.target, tester.getRect(find.byType(CatalogTitle)));
    });

    testWidgets('a host that reserves no anchor browses unchanged', (
      tester,
    ) async {
      GlobalKey? handedBack;

      await pumpChrome(
        tester,
        CatalogPage(
          spec: specFor(openSource()),
          onSwitchSource: (key) => handedBack = key,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('A source'));

      // Carina's own key, still on the name the switcher hangs from.
      expect(handedBack, isNotNull);
      expect(
        tester.getRect(find.byKey(handedBack!)),
        tester.getRect(find.byType(CatalogTitle)),
      );
    });
  });

  testWidgets('both hosts draw the same body for the same source', (
    tester,
  ) async {
    await pumpChrome(tester, CatalogPage(spec: specFor(openSource())));
    await tester.pumpAndSettle();
    final pageRows = find.byType(CatalogEntryRow).evaluate().length;

    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpChrome(
      tester,
      CatalogSheet(spec: specFor(openSource()), scrollController: controller),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CatalogEntryRow).evaluate().length, pageRows);
  });
}
