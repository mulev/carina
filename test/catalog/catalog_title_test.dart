// Ported from fablum's opds_catalog_title_test.dart: the chevron is an
// affordance, so it is drawn only where it does something.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  testWidgets('a host that cannot switch sources draws the name alone', (
    tester,
  ) async {
    await pumpChrome(tester, const CatalogTitle(name: 'A source'));

    expect(find.text('A source'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsNothing);
  });

  testWidgets('a host that can switch draws the chevron', (tester) async {
    await pumpChrome(
      tester,
      CatalogTitle(name: 'A source', onSwitchSource: () {}),
    );

    expect(find.byIcon(Icons.expand_more), findsOneWidget);
  });

  testWidgets('the node says what the button does as well as its name', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogTitle(name: 'A source', onSwitchSource: () {}),
    );

    expect(
      tester.getSemantics(find.byType(CatalogTitle)),
      containsSemantics(label: 'A source, Catalogs', isButton: true),
    );
  });

  testWidgets('tapping the name opens the switcher', (tester) async {
    var opened = 0;
    await pumpChrome(
      tester,
      CatalogTitle(name: 'A source', onSwitchSource: () => opened++),
    );

    await tester.tap(find.text('A source'));
    expect(opened, 1);
  });

  testWidgets('the anchor key lands on the control the switcher hangs from', (
    tester,
  ) async {
    final key = GlobalKey();
    await pumpChrome(
      tester,
      CatalogTitle(name: 'A source', anchorKey: key, onSwitchSource: () {}),
    );

    expect(key.currentContext, isNotNull);
  });

  testWidgets('the source\'s own name is never translated', (tester) async {
    await pumpChrome(tester, const CatalogTitle(name: 'Projekt Gutenberg'));

    expect(find.text('Projekt Gutenberg'), findsOneWidget);
  });
}
