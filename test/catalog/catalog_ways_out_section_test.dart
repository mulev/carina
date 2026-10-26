// Ported from fablum's opds_ways_out_section_test.dart and
// opds_ways_out_recorded_test.dart: the source's own titles, verbatim, and
// nothing at all where it published none.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogLink wayOut(String href, {String? title}) =>
      catalogLink(href: href, rel: CatalogLinkRel.related, title: title);

  Future<List<String>> pumpSection(
    WidgetTester tester,
    List<CatalogLink> waysOut,
  ) async {
    final opened = <String>[];
    await pumpChrome(
      tester,
      CatalogWaysOutSection(
        waysOut: waysOut,
        onOpen: (link) => opened.add(link.href),
      ),
    );
    return opened;
  }

  testWidgets('a source that published none draws nothing at all', (
    tester,
  ) async {
    await pumpSection(tester, const []);

    expect(find.byType(CatalogItemSection), findsNothing);
  });

  testWidgets('the section counts the ways out it drew', (tester) async {
    await pumpSection(tester, [
      wayOut('/austen', title: 'By Austen, Jane…'),
      wayOut('/fiction', title: 'More Fiction'),
    ]);

    expect(find.text('More from this catalog (2)'), findsOneWidget);
  });

  testWidgets('a title is drawn exactly as the source wrote it', (
    tester,
  ) async {
    await pumpSection(tester, [wayOut('/austen', title: 'By Austen, Jane…')]);

    await tester.tap(find.text('More from this catalog (1)'));
    await tester.pumpAndSettle();
    expect(find.text('By Austen, Jane…'), findsOneWidget);
  });

  testWidgets('an untitled link is not drawn, and not counted', (tester) async {
    await pumpSection(tester, [
      wayOut('/austen', title: 'By Austen, Jane…'),
      wayOut('/untitled'),
    ]);

    expect(find.text('More from this catalog (1)'), findsOneWidget);
  });

  testWidgets('a tapped way out reports its own link', (tester) async {
    final opened = await pumpSection(tester, [
      wayOut('/austen', title: 'By Austen, Jane…'),
    ]);

    await tester.tap(find.text('More from this catalog (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('By Austen, Jane…'));
    expect(opened, ['/austen']);
  });

  testWidgets('a row is a button a screen reader can activate', (tester) async {
    final opened = await pumpSection(tester, [
      wayOut('/austen', title: 'By Austen, Jane…'),
    ]);

    await tester.tap(find.text('More from this catalog (1)'));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.text('By Austen, Jane…')),
      containsSemantics(isButton: true, hasTapAction: true),
    );
    expect(opened, isEmpty);
  });
}
