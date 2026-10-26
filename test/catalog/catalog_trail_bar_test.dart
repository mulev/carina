// Ported from fablum's opds_catalog_trail_test.dart: every crumb but the last
// navigates, the front page is a glyph with the source's name on it, and the
// column stands whether there are crumbs or not.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  const crumbs = [
    CatalogCrumb(url: '/front', title: 'A source'),
    CatalogCrumb(url: '/popular', title: 'Popular'),
    CatalogCrumb(url: '/austen', title: 'Austen, Jane'),
  ];

  Future<List<int>> pumpTrail(
    WidgetTester tester, {
    List<CatalogCrumb> trail = crumbs,
  }) async {
    final tapped = <int>[];
    await pumpChrome(
      tester,
      CatalogTrailBar(crumbs: trail, onCrumbTap: tapped.add),
    );
    return tapped;
  }

  testWidgets('every crumb after the front page is a word', (tester) async {
    await pumpTrail(tester);

    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('Austen, Jane'), findsOneWidget);
    expect(find.text('A source'), findsNothing);
  });

  testWidgets('the front page is a glyph carrying the source\'s name', (
    tester,
  ) async {
    await pumpTrail(tester);

    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
    expect(
      tester.getSemantics(find.byIcon(Icons.home_outlined)),
      containsSemantics(label: 'A source front page', isButton: true),
    );
  });

  testWidgets('tapping the glyph walks back to the front page', (tester) async {
    final tapped = await pumpTrail(tester);

    await tester.tap(find.byIcon(Icons.home_outlined));
    expect(tapped, [0]);
  });

  testWidgets('an earlier crumb walks to its own index', (tester) async {
    final tapped = await pumpTrail(tester);

    await tester.tap(find.text('Popular'));
    expect(tapped, [1]);
  });

  testWidgets('the crumb on screen is where the reader already is', (
    tester,
  ) async {
    final tapped = await pumpTrail(tester);

    await tester.tap(find.text('Austen, Jane'));
    expect(tapped, isEmpty);
    expect(
      tester.getSemantics(find.text('Austen, Jane')),
      containsSemantics(isSelected: true),
    );
  });

  testWidgets('a long crumb ellipsizes rather than overflowing', (
    tester,
  ) async {
    await pumpTrail(
      tester,
      trail: const [
        CatalogCrumb(url: '/front', title: 'A source'),
        CatalogCrumb(
          url: '/long',
          title: 'An extremely long shelf name the source itself wrote out',
        ),
      ],
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('the front page carries no trail, and the column still stands', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogTrailBar.above(
        crumbs: const [CatalogCrumb(url: '/front', title: 'A source')],
        onCrumbTap: (_) {},
        body: const Text('the list'),
      ),
    );

    expect(find.byType(CatalogTrailBar), findsNothing);
    expect(find.text('the list'), findsOneWidget);
  });

  testWidgets('a trail above a body keeps the body as the second child', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogTrailBar.above(
        crumbs: crumbs,
        onCrumbTap: (_) {},
        body: const Text('the list'),
      ),
    );

    expect(find.byType(CatalogTrailBar), findsOneWidget);
    expect(find.text('the list'), findsOneWidget);
  });
}
