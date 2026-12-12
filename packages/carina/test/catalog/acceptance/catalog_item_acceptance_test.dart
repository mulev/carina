// Ported from fablum's catalog_book_acceptance_test.dart: open an item, take
// it, and leave the page the way the reader came into it.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_chrome_harness.dart';
import 'acceptance_catalog_harness.dart';

void main() {
  testWidgets('opening a row puts the source\'s own page up', (tester) async {
    await openCatalog(tester, source: acceptanceSource());

    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogItemPage), findsOneWidget);
    expect(find.text('An author'), findsWidgets);
    expect(find.text('Add to collection'), findsOneWidget);
  });

  testWidgets('the button runs the app\'s own pipeline', (tester) async {
    final acquired = <String>[];
    await openCatalog(
      tester,
      source: acceptanceSource(),
      onAcquire: (entry, link) async => acquired.add(link.href),
    );

    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to collection'));
    await tester.pumpAndSettle();

    expect(acquired, ['https://source.test/1.epub']);
  });

  testWidgets('a refused gate takes nothing', (tester) async {
    final acquired = <String>[];
    await openCatalog(
      tester,
      source: acceptanceSource(),
      canAcquire: (_) async => false,
      onAcquire: (entry, link) async => acquired.add(link.href),
    );

    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to collection'));
    await tester.pumpAndSettle();

    expect(acquired, isEmpty);
  });

  testWidgets('a row the collection holds never reaches the page', (
    tester,
  ) async {
    await openCatalog(
      tester,
      source: acceptanceSource(),
      owned: {'1': ownedMatch('held', title: 'Item 1')},
    );

    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogItemPage), findsNothing);
  });

  testWidgets('the item\'s page is a sheet in the single-column band', (
    tester,
  ) async {
    await openCatalog(tester, source: acceptanceSource());

    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('closing the page leaves the list where it was', (tester) async {
    await openCatalog(tester, source: acceptanceSource());
    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogItemPage), findsNothing);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('a wide window opens the same page as a pane', (tester) async {
    await openCatalog(tester, source: acceptanceSource(), size: paneWindow);

    await tester.tap(find.text('Item 1').first);
    await tester.pumpAndSettle();

    expect(find.byType(CatalogItemPage), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
