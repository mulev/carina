// Ported from fablum's opds_book_section_test.dart: a section opens shut, its
// rows are absent until it is opened, and a count is drawn only where one was
// given.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  testWidgets('a section opens shut, with its rows out of the tree', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      const CatalogItemSection(
        title: 'Other formats',
        children: [Text('EPUB')],
      ),
    );

    expect(find.text('Other formats'), findsOneWidget);
    expect(find.text('EPUB'), findsNothing);
  });

  testWidgets('tapping the header puts its rows on screen', (tester) async {
    await pumpChrome(
      tester,
      const CatalogItemSection(
        title: 'Other formats',
        children: [Text('EPUB')],
      ),
    );

    await tester.tap(find.text('Other formats'));
    await tester.pumpAndSettle();
    expect(find.text('EPUB'), findsOneWidget);
  });

  testWidgets('a count is drawn beside the title where one was given', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      const CatalogItemSection(
        title: 'Other formats',
        count: 3,
        children: [Text('EPUB')],
      ),
    );

    expect(find.text('Other formats (3)'), findsOneWidget);
  });

  testWidgets('a section where a count says nothing draws none', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      const CatalogItemSection(
        title: 'More information',
        children: [Text('A description')],
      ),
    );

    expect(find.text('More information'), findsOneWidget);
  });
}
