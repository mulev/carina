// Ported from fablum's opds_catalog_body_test.dart and its five siblings
// (levels, grouping, search, link-out, download-failure). The donor's harness
// booted a download manager and a service locator; carina's body takes every
// collaborator as a parameter, so each state is one constructor call.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  const level = 'https://source.test/shelf';

  CatalogEntry item(String id) => catalogEntry(
    id: id,
    title: 'Item $id',
    links: [catalogLink(href: 'https://source.test/$id.epub')],
  );

  CatalogEntry folder(String id, {String host = 'source.test'}) => catalogEntry(
    id: id,
    title: 'Folder $id',
    links: [catalogNavigationLink(href: 'https://$host/$id')],
  );

  Future<void> pumpBody(
    WidgetTester tester, {
    CatalogFeed? feed,
    List<CatalogEntry>? visibleEntries,
    bool isLoading = false,
    CatalogFetchError? error,
    CatalogSearchController? search,
    OwnedItems? ownedItems,
    CatalogStatusLineSpec? statusLineSpec,
    bool canGroup = false,
    CatalogEntryPredicate? opensItemPage,
    VoidCallback? onLoadMore,
    bool isLoadingNextPage = false,
    void Function(CatalogEntry)? onOpenItem,
    void Function(CatalogEntry)? onOpenLevel,
    ValueChanged<String>? onExampleTap,
    VoidCallback? onClearSearch,
    VoidCallback? onRetry,
    VoidCallback? onBackToFrontPage,
    String? failureWhat,
    Size size = phoneWindow,
  }) => pumpChrome(
    tester,
    CatalogBody(
      feed: feed,
      visibleEntries: visibleEntries,
      opensItemPage: opensItemPage,
      isLoading: isLoading,
      error: error,
      searchController: search ?? CatalogSearchController(),
      ownedItems: ownedItems,
      ownedLabel: 'In your collection',
      sourceUrl: level,
      sourceName: 'A source',
      levelTitle: 'Popular',
      statusLineSpec: statusLineSpec,
      canGroup: canGroup,
      onRefresh: () async {},
      onRetry: onRetry ?? () {},
      onClearSearch: onClearSearch ?? () {},
      onOpenItem: onOpenItem ?? (_) {},
      onOpenLevel: onOpenLevel ?? (_) {},
      onExampleTap: onExampleTap,
      onLoadMore: onLoadMore,
      isLoadingNextPage: isLoadingNextPage,
      onBackToFrontPage: onBackToFrontPage,
      failureWhat: failureWhat,
    ),
    size: size,
  );

  group('the five states of one level', () {
    testWidgets('a level being asked for is a spinner', (tester) async {
      await pumpBody(tester, isLoading: true);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('a level that would not open fills the screen', (tester) async {
      await pumpBody(
        tester,
        error: const CatalogRefusedError(level),
        failureWhat: 'Popular',
      );

      expect(find.text('A source would not open Popular.'), findsOneWidget);
    });

    testWidgets('a level that answered nothing says which level it was', (
      tester,
    ) async {
      await pumpBody(tester, feed: catalogFeed());

      expect(find.text('Popular is empty.'), findsOneWidget);
    });

    testWidgets('a level with rows draws one per row', (tester) async {
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [item('1'), item('2')]),
      );

      expect(find.byType(CatalogEntryRow), findsNWidgets(2));
    });

    testWidgets('a failure over a loaded level keeps the list under it', (
      tester,
    ) async {
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [item('1')]),
        error: const CatalogBusyError(level),
      );

      expect(find.byType(CatalogEntryRow), findsOneWidget);
      expect(find.text('A source is busy right now.'), findsOneWidget);
    });
  });

  group('which rows are rows', () {
    testWidgets('a folder off this source\'s origin is a row', (tester) async {
      await pumpBody(tester, feed: catalogFeed(entries: [folder('a')]));

      expect(find.text('Folder a'), findsOneWidget);
    });

    testWidgets('a folder that leaves the origin follows the rows', (
      tester,
    ) async {
      await pumpBody(
        tester,
        feed: catalogFeed(
          entries: [
            item('1'),
            folder('out', host: 'elsewhere.test'),
          ],
        ),
      );

      final rows = tester
          .widgetList<CatalogEntryRow>(find.byType(CatalogEntryRow))
          .toList();
      expect(rows.map((row) => row.isLinkOut), [false, true]);
    });

    testWidgets('the app\'s own narrowing decides what is drawn', (
      tester,
    ) async {
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [item('1'), item('2')]),
        visibleEntries: [item('2')],
      );

      expect(find.text('Item 1'), findsNothing);
      expect(find.text('Item 2'), findsOneWidget);
    });
  });

  group('search', () {
    CatalogSearchController searching(String query) => CatalogSearchController()
      ..service = const CatalogSearchService(
        template: 'https://source.test/search?q={searchTerms}',
        examples: ['whales'],
      )
      ..activateSearch()
      ..performSearch(query);

    testWidgets('a fruitless search names the source and the query', (
      tester,
    ) async {
      await pumpBody(tester, feed: catalogFeed(), search: searching('whales'));

      expect(
        find.text('Nothing in A source matches “whales”.'),
        findsOneWidget,
      );
      expect(find.text('Clear Search'), findsOneWidget);
    });

    testWidgets('clearing the search is the only button that state has', (
      tester,
    ) async {
      var cleared = 0;
      await pumpBody(
        tester,
        feed: catalogFeed(),
        search: searching('whales'),
        onClearSearch: () => cleared++,
      );

      await tester.tap(find.text('Clear Search'));
      expect(cleared, 1);
    });

    testWidgets('a search that matched rows keeps every one of them', (
      tester,
    ) async {
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [folder('author'), item('1')]),
        search: searching('austen'),
      );

      // Both rows are results: a match row the source answered with is not a
      // link out, whatever its link says.
      expect(find.byType(CatalogEntryRow), findsNWidgets(2));
    });

    testWidgets('an opened field with no query shows the source\'s examples', (
      tester,
    ) async {
      final controller = CatalogSearchController()
        ..service = const CatalogSearchService(
          template: 'https://source.test/search?q={searchTerms}',
          examples: ['whales'],
        )
        ..activateSearch();
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [item('1')]),
        search: controller,
        onExampleTap: (_) {},
      );

      expect(find.text('whales'), findsOneWidget);
      expect(find.byType(CatalogEntryRow), findsNothing);
    });
  });

  group('the line above the list', () {
    testWidgets('the host\'s own line is drawn where it gave one', (
      tester,
    ) async {
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [item('1')]),
        statusLineSpec: const CatalogStatusLineSpec(
          kind: CatalogListKind.wayIn,
          subject: 'Popular',
        ),
      );

      expect(find.text("Popular · the catalog's own order"), findsOneWidget);
    });

    testWidgets('a grouped list replaces that line with its own', (
      tester,
    ) async {
      await pumpBody(
        tester,
        canGroup: true,
        feed: catalogFeed(
          entries: [
            for (final id in ['1', '2'])
              catalogEntry(
                id: id,
                title: 'Item \$id',
                subjects: [catalogSubject('Fiction')],
                links: [catalogLink(href: '/\$id.epub')],
              ),
          ],
        ),
        statusLineSpec: const CatalogStatusLineSpec(
          kind: CatalogListKind.wayIn,
          subject: 'Popular',
        ),
      );

      expect(find.text("Popular · the catalog's own order"), findsNothing);
      expect(
        find.text('The 2 items on this screen, by Subject'),
        findsOneWidget,
      );
    });

    testWidgets('a row that links sideways keeps the host\'s own line', (
      tester,
    ) async {
      await pumpBody(
        tester,
        canGroup: true,
        // A row that offers a file and leads to the author's other books: an
        // item by [CatalogBody.opensItem], a way in by [opensItemPage]. The
        // narrower answer is the one grouping reads, so the source's own shape
        // stands and the line under the trail is still the host's.
        opensItemPage: (_) => false,
        feed: catalogFeed(
          entries: [
            for (final id in ['1', '2'])
              catalogEntry(
                id: id,
                title: 'Item $id',
                summary: '18 books',
                subjects: [catalogSubject('Fiction')],
                links: [
                  catalogLink(href: '/$id.epub'),
                  catalogLink(
                    href: '/author/$id',
                    rel: CatalogLinkRel.related,
                    title: 'Other books by this author',
                  ),
                ],
              ),
          ],
        ),
        statusLineSpec: const CatalogStatusLineSpec(
          kind: CatalogListKind.wayIn,
          subject: 'Popular',
        ),
      );

      expect(find.text("Popular · the catalog's own order"), findsOneWidget);
      expect(find.text('The 2 items on this screen, by Subject'), findsNothing);
      // And the same answer decides the note: a way in draws the source's own.
      expect(find.text('18 books'), findsNWidgets(2));
    });
  });

  group('paging', () {
    testWidgets('a page in flight draws its spinner under the rows', (
      tester,
    ) async {
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [item('1')]),
        isLoadingNextPage: true,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('a level that advertises no next page never asks', (
      tester,
    ) async {
      var asked = 0;
      await pumpBody(
        tester,
        feed: catalogFeed(entries: [item('1')]),
        onLoadMore: () => asked++,
      );
      await tester.pump();

      expect(asked, 0);
    });

    testWidgets('a level that does advertises one asks at its last row', (
      tester,
    ) async {
      var asked = 0;
      await pumpBody(
        tester,
        feed: catalogFeed(
          entries: [item('1')],
          links: [catalogLink(href: '/page2', rel: CatalogLinkRel.next)],
        ),
        onLoadMore: () => asked++,
      );
      await tester.pump();

      expect(asked, greaterThan(0));
    });
  });

  testWidgets('a tapped row opens what the row is', (tester) async {
    final items = <String>[];
    final levels = <String>[];
    await pumpBody(
      tester,
      feed: catalogFeed(entries: [item('1'), folder('a')]),
      onOpenItem: (entry) => items.add(entry.id),
      onOpenLevel: (entry) => levels.add(entry.id),
    );

    await tester.tap(find.text('Item 1'));
    await tester.tap(find.text('Folder a'));
    expect(items, ['1']);
    expect(levels, ['a']);
  });
}
