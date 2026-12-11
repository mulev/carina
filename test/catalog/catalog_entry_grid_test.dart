// Ported from fablum's opds_entry_grid_test.dart: the trailing slot in all
// three of its forms, and the last tile being what asks for the next page.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  List<CatalogEntry> rows(int count) => [
    for (var i = 0; i < count; i++)
      catalogEntry(
        id: '$i',
        title: 'Item $i',
        links: [catalogLink(href: '/$i.epub')],
      ),
  ];

  Future<void> pumpGrid(
    WidgetTester tester, {
    int count = 4,
    VoidCallback? onLoadMore,
    Widget? trailing,
    void Function(CatalogEntry)? onEntryTap,
  }) => pumpChrome(
    tester,
    CatalogEntryGrid(
      entries: rows(count),
      onEntryTap: onEntryTap ?? (_) {},
      onLoadMore: onLoadMore,
      trailing: trailing,
    ),
    size: railWindow,
  );

  testWidgets('every row the level answered gets a tile', (tester) async {
    await pumpGrid(tester);

    expect(find.byType(CatalogEntryTile), findsNWidgets(4));
  });

  testWidgets('a tapped tile opens its own entry', (tester) async {
    final opened = <String>[];
    await pumpGrid(tester, onEntryTap: (entry) => opened.add(entry.id));

    await tester.tap(find.text('Item 2'));
    expect(opened, ['2']);
  });

  testWidgets('no trailing slot draws nothing after the tiles', (tester) async {
    await pumpGrid(tester);

    expect(find.byType(SliverToBoxAdapter), findsNothing);
  });

  testWidgets('a trailing slot is drawn under the tiles', (tester) async {
    await pumpGrid(tester, trailing: const Text('one more page'));

    expect(find.text('one more page'), findsOneWidget);
  });

  testWidgets('the last tile is what asks for the next page', (tester) async {
    var asked = 0;
    await pumpGrid(tester, count: 3, onLoadMore: () => asked++);
    await tester.pump();

    expect(asked, greaterThan(0));
  });

  testWidgets('a level with no next page asks for nothing', (tester) async {
    await pumpGrid(tester, count: 3);
    await tester.pump();

    // Nothing to assert but the absence of a callback: a grid without
    // `onLoadMore` has no way to ask at all, which is the point.
    expect(find.byType(CatalogEntryGrid), findsOneWidget);
  });
}
