// Ported from fablum's opds_catalog_hosts_test.dart, opds_catalog_page_test
// and opds_catalog_sheet_test: the two hosts put the same session under two
// frames, and neither owns any catalog state.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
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
