// Ported from fablum's opds_entry_tile_test.dart. The donor's tile fetched
// through a global cover cache; carina's draws generated art unless the app
// handed it a cache, which is what keeps a tile suite free of HTTP.
import 'package:carina/catalog.dart';
import 'package:carina/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry entry({String? cover, String? author = 'An author'}) =>
      catalogEntry(
        id: '1',
        title: 'An item',
        author: author,
        links: [
          catalogLink(href: '/1.epub'),
          if (cover != null)
            catalogLink(href: cover, rel: CatalogLinkRel.thumbnail),
        ],
      );

  testWidgets('a source that published no cover gets generated art', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      SizedBox(width: 150, child: CatalogEntryTile(entry: entry())),
    );

    expect(find.byType(GeneratedCoverArt), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a cover with no cache to read it through draws the art too', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      SizedBox(
        width: 150,
        child: CatalogEntryTile(entry: entry(cover: 'https://art.test/1.jpg')),
      ),
    );

    expect(find.byType(GeneratedCoverArt), findsOneWidget);
  });

  testWidgets('the source\'s own title and author are the label', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      SizedBox(width: 150, child: CatalogEntryTile(entry: entry())),
    );

    final semantics = tester.getSemantics(find.byType(CatalogEntryTile));
    expect(semantics.label, 'An item, An author');
  });

  testWidgets('an owned tile says so in the app\'s words', (tester) async {
    await pumpChrome(
      tester,
      SizedBox(
        width: 150,
        child: CatalogEntryTile(
          entry: entry(),
          isOwned: true,
          ownedLabel: 'In your collection',
        ),
      ),
    );

    expect(find.text('In your collection'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(CatalogEntryTile)).label,
      'An item, An author, In your collection',
    );
  });

  testWidgets('a tile with no tap is not a button', (tester) async {
    await pumpChrome(
      tester,
      SizedBox(width: 150, child: CatalogEntryTile(entry: entry())),
    );

    expect(
      tester.getSemantics(find.byType(CatalogEntryTile)),
      isNot(isSemantics(isButton: true)),
    );
  });

  testWidgets('a tapped tile reports itself once', (tester) async {
    var taps = 0;
    await pumpChrome(
      tester,
      SizedBox(
        width: 150,
        child: CatalogEntryTile(entry: entry(), onTap: () => taps++),
      ),
    );

    await tester.tap(find.byType(CatalogEntryTile));
    expect(taps, 1);
  });

  testWidgets('the mark line is reserved whether or not it is drawn', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      Row(
        children: [
          SizedBox(width: 150, child: CatalogEntryTile(entry: entry())),
          SizedBox(
            width: 150,
            child: CatalogEntryTile(
              entry: entry(),
              isOwned: true,
              ownedLabel: 'Held',
            ),
          ),
        ],
      ),
    );

    final sizes = tester
        .widgetList<CatalogEntryTile>(find.byType(CatalogEntryTile))
        .map((tile) => tester.getSize(find.byWidget(tile)).height)
        .toList();
    expect(sizes.first, sizes.last);
  });

  testWidgets('the cell extent is exactly the tile it holds', (tester) async {
    late double extent;
    await pumpChrome(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 150,
          child: Builder(
            builder: (context) {
              extent = CatalogEntryTile.extentFor(context, 150);
              return CatalogEntryTile(entry: entry());
            },
          ),
        ),
      ),
    );

    // The grid sizes every cell from `extentFor` and the tile fills whatever
    // cell it is given, so the honest comparison is against what the tile's
    // own column asks for. Anything `extentFor` counts on top of that is dead
    // space in every row — 26 points of it cost a landscape iPad a whole row.
    expect(
      extent,
      moreOrLessEquals(
        tester
            .renderObject<RenderBox>(find.byType(CatalogEntryTile))
            .getMaxIntrinsicHeight(150),
        epsilon: 0.05,
      ),
    );
  });
}
