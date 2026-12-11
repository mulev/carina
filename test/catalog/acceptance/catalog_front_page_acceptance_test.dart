// Ported from fablum's catalog_front_page_acceptance_test.dart: each of the
// six states one open of a source can produce renders its own surface.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:carina/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_feed_builders.dart';
import 'acceptance_catalog_harness.dart';

void main() {
  testWidgets('opening: the ways in and the items are both skeletons', (
    tester,
  ) async {
    final source = acceptanceSource();
    source.pending[frontUrl] = Completer<CatalogFeed>();
    await openCatalog(tester, source: source, settle: false);

    expect(find.byType(CarinaSkeletonRow), findsWidgets);
    expect(find.byType(CatalogWayInChip), findsNothing);

    source.pending
        .remove(frontUrl)!
        .complete(
          catalogFeed(
            title: 'A source',
            entries: [acceptanceWayIn('Popular', popularUrl)],
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('half open: the ways in are live while the items come', (
    tester,
  ) async {
    final source = acceptanceSource();
    source.pending[popularUrl] = Completer<CatalogFeed>();
    await openCatalog(tester, source: source, settle: false);

    expect(find.byType(CatalogWayInChip), findsWidgets);
    expect(find.byType(CarinaSkeletonRow), findsWidgets);

    source.pending
        .remove(popularUrl)!
        .complete(
          catalogFeed(title: 'Popular', entries: [acceptanceItem('1')]),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('open: the ways in and the items are both on screen', (
    tester,
  ) async {
    await openCatalog(tester, source: acceptanceSource());

    expect(find.byType(CatalogWayInChip), findsWidgets);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('no items: the ways in stay and the area carries the ending', (
    tester,
  ) async {
    final source = acceptanceSource()
      ..failures[popularUrl] = const CatalogBusyError(popularUrl);
    await openCatalog(tester, source: source);

    expect(find.byType(CatalogWayInChip), findsWidgets);
    expect(find.text('A source is busy right now.'), findsOneWidget);
  });

  testWidgets('no root: the whole screen is the ending', (tester) async {
    final source = acceptanceSource()
      ..failures[frontUrl] = const CatalogGoneError(frontUrl);
    await openCatalog(tester, source: source);

    expect(find.byType(CatalogWayInChip), findsNothing);
    expect(find.textContaining('no longer has'), findsOneWidget);
  });

  testWidgets('nothing to show: a front page with neither says so', (
    tester,
  ) async {
    final source = acceptanceSource()
      ..feeds[frontUrl] = catalogFeed(title: 'A source');
    await openCatalog(tester, source: source);

    expect(find.text('A source published nothing to show.'), findsOneWidget);
  });

  testWidgets('a root that lists its items itself needs no second request', (
    tester,
  ) async {
    final source = acceptanceSource()
      ..feeds[frontUrl] = catalogFeed(
        title: 'A source',
        entries: [acceptanceItem('1')],
      );
    await openCatalog(tester, source: source);

    expect(source.requested, [frontUrl]);
    expect(find.byType(CatalogWayInChip), findsNothing);
    expect(find.text('Item 1'), findsOneWidget);
  });
}
