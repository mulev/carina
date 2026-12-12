// Ported from fablum's catalog_list_acceptance_test.dart: open a source, walk
// a way in, walk back, and the trail and the owned marks agree at every step.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_chrome_harness.dart';
import '../catalog_feed_builders.dart';
import 'acceptance_catalog_harness.dart';

void main() {
  testWidgets('a source opens on its own front page', (tester) async {
    await openCatalog(tester, source: acceptanceSource());

    expect(find.text('A source'), findsOneWidget);
    expect(find.text('Popular 42'), findsOneWidget);
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.byType(CatalogTrailBar), findsNothing);
  });

  testWidgets('walking a way in puts a crumb on the trail', (tester) async {
    await openCatalog(tester, source: acceptanceSource());

    await tester.tap(find.text('Popular 42'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogTrailBar), findsOneWidget);
    expect(find.text('Popular'), findsWidgets);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('walking back takes the crumb off again', (tester) async {
    await openCatalog(tester, source: acceptanceSource());
    await tester.tap(find.text('Popular 42'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogTrailBar), findsNothing);
    expect(find.text('Popular 42'), findsOneWidget);
  });

  testWidgets('the marks follow the list the reader is looking at', (
    tester,
  ) async {
    await openCatalog(
      tester,
      source: acceptanceSource(),
      owned: {'1': ownedMatch('held', title: 'Item 1')},
    );

    expect(find.text('In your collection'), findsOneWidget);

    await tester.tap(find.text('Popular 42'));
    await tester.pumpAndSettle();

    // The same row, one level down, carries the same mark.
    expect(find.text('In your collection'), findsOneWidget);
  });

  testWidgets('a level that answered nothing says which level it was', (
    tester,
  ) async {
    final source = acceptanceSource();
    await openCatalog(tester, source: source);

    await tester.tap(find.text('Recent 42'));
    await tester.pumpAndSettle();

    expect(find.text('Recent is empty.'), findsOneWidget);
  });

  testWidgets('the line under the trail names the level the rows are in', (
    tester,
  ) async {
    // Rows that share nothing cannot be grouped, so the line is the one the
    // source's own shape wrote.
    final source = acceptanceSource()
      ..feeds[popularUrl] = catalogFeed(
        title: 'Popular',
        entries: [
          catalogEntry(
            id: '1',
            title: 'Item 1',
            author: 'One author',
            links: [catalogLink(href: 'https://source.test/1.epub')],
          ),
          catalogEntry(
            id: '2',
            title: 'Item 2',
            author: 'Another author',
            links: [catalogLink(href: 'https://source.test/2.epub')],
          ),
        ],
      );
    await openCatalog(tester, source: source);

    await tester.tap(find.text('Popular 42'));
    await tester.pumpAndSettle();

    // Depth two is a way in, so the line says whose order the rows are in;
    // the count the source wrote rides on the chip above it.
    expect(find.text("Popular · the catalog's own order"), findsOneWidget);
  });

  testWidgets('a wide window stands the rail beside a grid of covers', (
    tester,
  ) async {
    await openCatalog(tester, source: acceptanceSource(), size: railWindow);

    expect(find.byType(CatalogRail), findsOneWidget);
    expect(find.byType(CatalogEntryGrid), findsOneWidget);
  });

  testWidgets(
    'a level the source left flat is grouped by what its rows carry',
    (tester) async {
      await openCatalog(tester, source: acceptanceSource(), size: railWindow);

      await tester.tap(find.text('Popular 42').first);
      await tester.pumpAndSettle();

      expect(find.byType(CatalogGroupedEntryList), findsOneWidget);
      expect(
        find.text('The 2 items on this screen, by Author'),
        findsOneWidget,
      );
    },
  );
}
