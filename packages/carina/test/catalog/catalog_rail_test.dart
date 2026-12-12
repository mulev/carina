// Ported from fablum's opds_catalog_rail_test.dart: what the rail pins, what
// it scrolls, and the short window where pinning would clip the ways in.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry wayIn(String title) => catalogEntry(
    id: title,
    title: title,
    links: [catalogNavigationLink(href: '/$title')],
  );

  Future<void> pumpRail(
    WidgetTester tester, {
    double height = 800,
    Widget? search,
    Widget? pills,
    int waysIn = 3,
    void Function(CatalogEntry)? onWayInTap,
  }) => pumpChrome(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 300,
        height: height,
        child: CatalogRail(
          name: const Text('A source'),
          search: search,
          pills: pills,
          waysIn: [for (var i = 0; i < waysIn; i++) wayIn('Shelf $i')],
          onWayInTap: onWayInTap ?? (_) {},
        ),
      ),
    ),
    size: railWindow,
  );

  testWidgets('the name, the field and the pills stand above the ways in', (
    tester,
  ) async {
    await pumpRail(
      tester,
      search: const Text('field'),
      pills: const Text('pills'),
    );

    expect(find.text('A source'), findsOneWidget);
    expect(find.text('field'), findsOneWidget);
    expect(find.text('pills'), findsOneWidget);
    expect(find.text('Shelf 0'), findsOneWidget);
  });

  testWidgets('a source with no search service gets no field', (tester) async {
    await pumpRail(tester);

    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a source that narrows nothing gets no pills', (tester) async {
    await pumpRail(tester, search: const Text('field'));

    expect(find.text('pills'), findsNothing);
  });

  testWidgets('every way in is a chip, and a tap reports its entry', (
    tester,
  ) async {
    final tapped = <String>[];
    await pumpRail(tester, onWayInTap: (entry) => tapped.add(entry.title));

    expect(find.byType(CatalogWayInChip), findsNWidgets(3));
    await tester.tap(find.text('Shelf 1'));
    expect(tapped, ['Shelf 1']);
  });

  testWidgets('a window too short to pin the head scrolls the whole rail', (
    tester,
  ) async {
    await pumpRail(
      tester,
      height: 200,
      search: const Text('field'),
      pills: const Text('pills'),
    );

    // One scrollable, holding the head as well as the chips.
    expect(find.byType(Scrollable), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Scrollable),
        matching: find.text('field'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a window the keyboard left nothing of still builds the head', (
    tester,
  ) async {
    // A keyboard over an integration suite's pinned `devicePixelRatio` is read
    // as an inset the size of the window, and the rail gets nothing at all
    // (`fablum-4v3d`). The head is built all the same — a scrolling list this
    // short is virtualised, and the field it drops is the one the reader is
    // typing into.
    await pumpRail(
      tester,
      height: 0,
      search: const Text('field'),
      pills: const Text('pills'),
    );

    expect(find.text('field'), findsOneWidget);
    expect(find.text('pills'), findsOneWidget);
  });

  testWidgets('a tall window keeps the head out of the scrollable', (
    tester,
  ) async {
    await pumpRail(
      tester,
      search: const Text('field'),
      pills: const Text('pills'),
    );

    expect(
      find.descendant(of: find.byType(ListView), matching: find.text('field')),
      findsNothing,
    );
  });
}
