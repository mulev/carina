// Ported from fablum's catalog_search_acceptance_test.dart: a search is a
// level of its own, searching again from inside one replaces that level, and
// clearing it walks back out.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_feed_builders.dart';
import 'acceptance_catalog_harness.dart';

void main() {
  FakeCatalogSource searchable() => acceptanceSource(withSearch: true)
    ..feeds['https://source.test/search?q=whales'] = catalogFeed(
      title: 'Results for whales',
      entries: [acceptanceItem('w1')],
    )
    ..feeds['https://source.test/search?q=austen'] = catalogFeed(
      title: 'Results for austen',
      entries: [acceptanceItem('a1')],
    )
    ..feeds['https://source.test/search?q=nothing'] = catalogFeed(
      title: 'Results for nothing',
    );

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField).first, query);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  testWidgets('a source that publishes a search draws the field', (
    tester,
  ) async {
    await openCatalog(tester, source: searchable());

    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('the answer is a level of its own', (tester) async {
    await openCatalog(tester, source: searchable());

    await search(tester, 'whales');

    expect(find.byType(CatalogTrailBar), findsOneWidget);
    expect(find.text('Item w1'), findsOneWidget);
  });

  testWidgets('the crumb takes the source\'s own words for the answer', (
    tester,
  ) async {
    await openCatalog(tester, source: searchable());

    await search(tester, 'whales');

    expect(find.text('Results for whales'), findsWidgets);
  });

  testWidgets('searching again from inside a search is one crumb, not two', (
    tester,
  ) async {
    await openCatalog(tester, source: searchable());
    await search(tester, 'whales');

    await search(tester, 'austen');

    expect(find.text('Item a1'), findsOneWidget);
    expect(find.text('Results for whales'), findsNothing);
    // Still one level below the front page.
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
  });

  testWidgets('a fruitless search says so in the source\'s name', (
    tester,
  ) async {
    await openCatalog(tester, source: searchable());

    await search(tester, 'nothing');

    expect(find.text('Nothing in A source matches “nothing”.'), findsOneWidget);
  });

  testWidgets('clearing a search walks back out of it', (tester) async {
    final source = searchable();
    await openCatalog(tester, source: source);
    await search(tester, 'nothing');
    final asked = source.requested.length;

    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogTrailBar), findsNothing);
    // Walking back to the front page costs no request.
    expect(source.requested.length, asked);
  });

  testWidgets('a source with no search service draws no field at all', (
    tester,
  ) async {
    await openCatalog(tester, source: acceptanceSource());

    expect(find.byType(TextField), findsNothing);
  });
}
