// Ported from fablum's opds_catalog_website_row_test.dart: the credit a
// source's terms ask for, opened through an injected launcher.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  testWidgets('a source that published no page for this item draws no row', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      const CatalogWebsiteRow(sourceName: 'A source', url: null),
    );

    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('the row names the source inside carina\'s own sentence', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      const CatalogWebsiteRow(
        sourceName: 'A source',
        url: 'https://source.test/item/1',
      ),
    );

    expect(find.text('Visit A source'), findsOneWidget);
  });

  testWidgets('tapping it opens the address the source published', (
    tester,
  ) async {
    final launcher = RecordingLauncher();
    await pumpChrome(
      tester,
      CatalogWebsiteRow(
        sourceName: 'A source',
        url: 'https://source.test/item/1',
        launch: launcher.call,
      ),
    );

    await tester.tap(find.text('Visit A source'));
    await tester.pump();
    expect(launcher.opened.single.toString(), 'https://source.test/item/1');
  });

  testWidgets('an address no browser can open is never handed over', (
    tester,
  ) async {
    final launcher = RecordingLauncher();
    await pumpChrome(
      tester,
      CatalogWebsiteRow(
        sourceName: 'A source',
        url: 'file:///etc/passwd',
        launch: launcher.call,
      ),
    );

    await tester.tap(find.text('Visit A source'));
    await tester.pump();
    expect(launcher.opened, isEmpty);
  });

  testWidgets('the row is a button a screen reader can activate', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      const CatalogWebsiteRow(
        sourceName: 'A source',
        url: 'https://source.test/item/1',
      ),
    );

    expect(
      tester.getSemantics(find.text('Visit A source')),
      containsSemantics(
        label: 'Visit A source',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });
}
