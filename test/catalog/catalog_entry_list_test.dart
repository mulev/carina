// New: the donor's `OpdsCatalogEntries` had no suite of its own — the shape
// it chooses was asserted through the body. Carina's choice is one widget, so
// it is asserted at the two window widths that produce the two shapes.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry row(String id) => catalogEntry(
    id: id,
    title: 'Item $id',
    links: [catalogLink(href: '/$id.epub')],
  );

  CatalogEntry linkOut(String id) => catalogEntry(
    id: id,
    title: 'Elsewhere $id',
    links: [catalogNavigationLink(href: 'https://elsewhere.test/$id')],
  );

  Future<void> pumpList(
    WidgetTester tester, {
    required Size size,
    int rows = 3,
    int linksOut = 0,
    VoidCallback? onLoadMore,
    bool hasNextPage = false,
    bool isLoadingNextPage = false,
  }) => pumpChrome(
    tester,
    CatalogEntryList(
      rows: [for (var i = 0; i < rows; i++) row('$i')],
      linksOut: [for (var i = 0; i < linksOut; i++) linkOut('out$i')],
      padding: EdgeInsets.zero,
      onRefresh: () async {},
      onEntryTap: (_) {},
      onLoadMore: onLoadMore,
      hasNextPage: hasNextPage,
      isLoadingNextPage: isLoadingNextPage,
      buildRow: (entry, {required isLinkOut}) =>
          Text('${isLinkOut ? 'out: ' : ''}${entry.title}'),
    ),
    size: size,
  );

  testWidgets('the single-column band draws the rows as a list', (
    tester,
  ) async {
    await pumpList(tester, size: phoneWindow);

    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(CatalogEntryGrid), findsNothing);
    expect(find.text('Item 0'), findsOneWidget);
  });

  testWidgets('a window with a rail draws the rows as a grid', (tester) async {
    await pumpList(tester, size: railWindow);

    expect(find.byType(CatalogEntryGrid), findsOneWidget);
  });

  testWidgets('the rows that leave the source follow the list', (tester) async {
    await pumpList(tester, size: phoneWindow, linksOut: 2);

    expect(find.text('out: Elsewhere out0'), findsOneWidget);
    expect(find.text('out: Elsewhere out1'), findsOneWidget);
  });

  testWidgets('the grid puts those rows under its tiles', (tester) async {
    await pumpList(tester, size: railWindow, linksOut: 1);

    expect(find.text('out: Elsewhere out0'), findsOneWidget);
  });

  testWidgets('a page in flight draws one spinner at the foot', (tester) async {
    await pumpList(tester, size: phoneWindow, isLoadingNextPage: true);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('the last row asks for the next page the level advertises', (
    tester,
  ) async {
    var asked = 0;
    await pumpList(
      tester,
      size: phoneWindow,
      hasNextPage: true,
      onLoadMore: () => asked++,
    );
    await tester.pump();

    expect(asked, greaterThan(0));
  });

  testWidgets('a level with no next page never asks', (tester) async {
    var asked = 0;
    await pumpList(tester, size: phoneWindow, onLoadMore: () => asked++);
    await tester.pump();

    expect(asked, 0);
  });

  testWidgets('both shapes are under one pull-to-refresh', (tester) async {
    await pumpList(tester, size: phoneWindow);
    expect(find.byType(RefreshIndicator), findsOneWidget);

    await pumpList(tester, size: railWindow);
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });
}
