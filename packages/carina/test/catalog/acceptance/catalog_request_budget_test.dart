// Ported from fablum's catalog_request_budget_test.dart: one open of a source
// costs the budgeted number of requests, and walking back costs none.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'acceptance_catalog_harness.dart';

void main() {
  testWidgets('one open of a recorded source costs two fetches and a probe', (
    tester,
  ) async {
    final source = acceptanceSource();

    await openCatalog(tester, source: source);

    expect(source.requested, [frontUrl, popularUrl]);
    expect(source.probes, 1);
  });

  testWidgets('a rebuild costs nothing at all', (tester) async {
    final source = acceptanceSource();
    await openCatalog(tester, source: source);
    final asked = source.requested.length;

    await tester.pump();
    await tester.pump();

    expect(source.requested.length, asked);
  });

  testWidgets('walking into a way in costs exactly one fetch', (tester) async {
    final source = acceptanceSource();
    await openCatalog(tester, source: source);
    final asked = source.requested.length;

    await tester.tap(find.text('Popular 42').first);
    await tester.pumpAndSettle();

    expect(source.requested.length, asked + 1);
  });

  testWidgets('walking back to the front page costs none', (tester) async {
    final source = acceptanceSource();
    await openCatalog(tester, source: source);
    await tester.tap(find.text('Popular 42').first);
    await tester.pumpAndSettle();
    final asked = source.requested.length;

    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();

    expect(source.requested.length, asked);
  });

  testWidgets('opening a row whose files it already has costs nothing', (
    tester,
  ) async {
    final source = acceptanceSource();
    await openCatalog(tester, source: source);
    final asked = source.requested.length;

    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();

    expect(source.requested.length, asked);
  });

  testWidgets('a source with no recorded way in walks them, once', (
    tester,
  ) async {
    final source = acceptanceSource()
      ..capabilities = const CatalogCapabilities(sourceDialect: 'test');

    await openCatalog(tester, source: source);

    // The first way in holds items, so the walk stops there.
    expect(source.requested, [frontUrl, popularUrl]);
  });
}
