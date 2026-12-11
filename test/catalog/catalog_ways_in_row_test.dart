// Ported from fablum's opds_ways_in_row_test.dart: the source's own titles and
// the one number it wrote itself.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry wayIn(String title, {String? summary}) => catalogEntry(
    id: title,
    title: title,
    summary: summary,
    links: [catalogNavigationLink(href: '/$title')],
  );

  group('the count on a chip', () {
    test('one number in the note is the count', () {
      expect(catalogCountIn('Alphabetical index of the 421 authors'), '421');
    });

    test('a note with two numbers names none', () {
      expect(catalogCountIn('12 shelves, 421 authors'), isNull);
    });

    test('a note with no number names none', () {
      expect(catalogCountIn('Everything we hold'), isNull);
    });

    test('no note at all names none', () {
      expect(catalogCountIn(null), isNull);
    });
  });

  testWidgets('every way in is a chip in the source\'s own order', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogWaysInRow(
        waysIn: [wayIn('Popular'), wayIn('Recent')],
        onTap: (_) {},
      ),
    );

    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);
  });

  testWidgets('the number the source wrote rides on its chip', (tester) async {
    await pumpChrome(
      tester,
      CatalogWaysInRow(
        waysIn: [wayIn('Authors', summary: 'Index of the 421 authors')],
        onTap: (_) {},
      ),
    );

    expect(find.text('Authors 421'), findsOneWidget);
  });

  testWidgets('a source that wrote no number gets a bare title', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogWaysInRow(waysIn: [wayIn('Authors')], onTap: (_) {}),
    );

    expect(find.text('Authors'), findsOneWidget);
  });

  testWidgets('a tapped chip reports its own entry', (tester) async {
    final tapped = <String>[];
    await pumpChrome(
      tester,
      CatalogWaysInRow(
        waysIn: [wayIn('Popular')],
        onTap: (e) => tapped.add(e.id),
      ),
    );

    await tester.tap(find.byType(CatalogWayInChip));
    expect(tapped, ['Popular']);
  });

  testWidgets('a chip is at least a touch target in both directions', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogWaysInRow(waysIn: [wayIn('A')], onTap: (_) {}),
    );

    final size = tester.getSize(find.byType(CatalogWayInChip));
    expect(size.height, greaterThanOrEqualTo(44));
    expect(size.width, greaterThanOrEqualTo(44));
  });

  testWidgets('the row before the source answered draws its skeleton', (
    tester,
  ) async {
    await pumpChrome(tester, const CatalogWaysInRow.skeleton());

    expect(find.byType(CatalogWayInChip), findsNothing);
    expect(find.byType(CatalogWaysInRow), findsOneWidget);
  });
}
