// Ported from fablum's opds_front_page_test.dart: one case per state the
// front-page controller can be in, plus the slots that stand down.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';
  const popular = 'https://source.test/popular';

  CatalogEntry wayIn(String title, {String? summary}) => catalogEntry(
    id: title,
    title: title,
    summary: summary,
    links: [catalogNavigationLink(href: popular)],
  );

  CatalogEntry item(String id) => catalogEntry(
    id: id,
    title: 'Item $id',
    links: [catalogLink(href: '/$id.epub')],
  );

  FakeCatalogSource sourceWith({
    required CatalogFeed root,
    CatalogFeed? items,
    Object? rootFailure,
    Object? itemsFailure,
  }) {
    final source = FakeCatalogSource()
      ..capabilities = const CatalogCapabilities(sourceDialect: 'test');
    if (rootFailure != null) {
      source.failures[front] = rootFailure;
    } else {
      source.feeds[front] = root;
    }
    if (itemsFailure != null) {
      source.failures[popular] = itemsFailure;
    } else if (items != null) {
      source.feeds[popular] = items;
    }
    return source;
  }

  Future<CatalogFrontPageController> pumpFrontPage(
    WidgetTester tester,
    FakeCatalogSource source, {
    bool settle = true,
    bool railHoldsSlots = false,
    Widget? pills,
    Widget? searchField,
    bool showingSearchExamples = false,
    void Function(CatalogEntry)? onWayInTap,
  }) async {
    final controller = CatalogFrontPageController(
      source,
      sourceUrl: front,
      savedTitle: 'A saved source',
    );
    addTearDown(controller.dispose);
    final load = controller.load();
    await pumpChrome(
      tester,
      CatalogFrontPage(
        controller: controller,
        onWayInTap: onWayInTap ?? (_) {},
        pills: pills,
        searchField: searchField,
        railHoldsSlots: railHoldsSlots,
        showingSearchExamples: showingSearchExamples,
        itemArea: (items, error) => Column(
          children: [
            if (error != null) Text('failed: ${error.runtimeType}'),
            for (final entry in items?.entries ?? const <CatalogEntry>[])
              Text(entry.title),
          ],
        ),
      ),
    );
    if (settle) {
      await load;
      await tester.pumpAndSettle();
    }
    return controller;
  }

  testWidgets('a source still opening draws a skeleton', (tester) async {
    final source = FakeCatalogSource();
    source.pending[front] = Completer<CatalogFeed>();
    await pumpFrontPage(tester, source, settle: false);
    await tester.pump();

    expect(find.byType(CarinaSkeletonRow), findsWidgets);
    source.pending[front]!.complete(catalogFeed());
    await tester.pumpAndSettle();
  });

  testWidgets('a source whose root would not open hands the host its ending', (
    tester,
  ) async {
    await pumpFrontPage(
      tester,
      sourceWith(
        root: catalogFeed(),
        rootFailure: const CatalogGoneError(front),
      ),
    );

    expect(find.text('failed: CatalogGoneError'), findsOneWidget);
  });

  testWidgets('a front page with neither ways in nor items says so', (
    tester,
  ) async {
    await pumpFrontPage(
      tester,
      sourceWith(root: catalogFeed(title: 'A source')),
    );

    expect(find.text('A source published nothing to show.'), findsOneWidget);
  });

  testWidgets('an open source draws its ways in and its items', (tester) async {
    await pumpFrontPage(
      tester,
      sourceWith(
        root: catalogFeed(title: 'A source', entries: [wayIn('Popular')]),
        items: catalogFeed(entries: [item('1')]),
      ),
    );

    expect(find.text('Popular'), findsWidgets);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('an items request that failed keeps the ways in', (tester) async {
    await pumpFrontPage(
      tester,
      sourceWith(
        root: catalogFeed(title: 'A source', entries: [wayIn('Popular')]),
        itemsFailure: const CatalogBusyError(popular),
      ),
    );

    expect(find.text('Popular'), findsWidgets);
    expect(find.text('failed: CatalogBusyError'), findsOneWidget);
  });

  testWidgets('the line names the way in the items came from', (tester) async {
    await pumpFrontPage(
      tester,
      sourceWith(
        root: catalogFeed(title: 'A source', entries: [wayIn('Popular')]),
        items: catalogFeed(entries: [item('1')]),
      ),
    );

    expect(find.text("Popular · the catalog's own order"), findsOneWidget);
  });

  testWidgets('a root that listed its items itself draws no chips', (
    tester,
  ) async {
    final root = catalogFeed(title: 'A source', entries: [item('1')]);
    await pumpFrontPage(tester, sourceWith(root: root));

    expect(find.byType(CatalogWaysInRow), findsNothing);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('a tapped way in is reported with the source\'s own entry', (
    tester,
  ) async {
    final tapped = <String>[];
    await pumpFrontPage(
      tester,
      sourceWith(
        root: catalogFeed(title: 'A source', entries: [wayIn('Popular')]),
        items: catalogFeed(entries: [item('1')]),
      ),
      onWayInTap: (entry) => tapped.add(entry.title),
    );

    await tester.tap(find.byType(CatalogWayInChip));
    expect(tapped, ['Popular']);
  });

  testWidgets('the rail holding the slots takes them off this screen', (
    tester,
  ) async {
    await pumpFrontPage(
      tester,
      sourceWith(
        root: catalogFeed(title: 'A source', entries: [wayIn('Popular')]),
        items: catalogFeed(entries: [item('1')]),
      ),
      railHoldsSlots: true,
      pills: const Text('pills'),
      searchField: const Text('field'),
    );

    expect(find.text('pills'), findsNothing);
    expect(find.text('field'), findsNothing);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('the examples stand the describing slots down', (tester) async {
    await pumpFrontPage(
      tester,
      sourceWith(
        root: catalogFeed(title: 'A source', entries: [wayIn('Popular')]),
        items: catalogFeed(entries: [item('1')]),
      ),
      showingSearchExamples: true,
      pills: const Text('pills'),
      searchField: const Text('field'),
    );

    expect(find.text('field'), findsOneWidget);
    expect(find.text('pills'), findsNothing);
    expect(find.byType(CatalogWaysInRow), findsNothing);
  });

  testWidgets('a source that publishes no search service draws no field', (
    tester,
  ) async {
    late Widget? field;
    await pumpChrome(
      tester,
      Builder(
        builder: (context) {
          field = CatalogFrontPage.searchFieldFor(
            context,
            search: CatalogSearchController(),
            onSubmitted: (_) {},
            onCancel: () {},
          );
          return const SizedBox();
        },
      ),
    );

    expect(field, isNull);
  });

  testWidgets('focusing the field is what opens the search', (tester) async {
    final search = CatalogSearchController()
      ..service = const CatalogSearchService(
        template: 'https://source.test/search?q={searchTerms}',
        examples: [],
      );
    await pumpChrome(
      tester,
      Builder(
        builder: (context) =>
            CatalogFrontPage.searchFieldFor(
              context,
              search: search,
              onSubmitted: (_) {},
              onCancel: () {},
            ) ??
            const SizedBox(),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(search.isSearchActive, isTrue);
  });
}
