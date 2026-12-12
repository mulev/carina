// Ported from fablum's opds_search_examples_test.dart: the source's words,
// verbatim, in the source's order, under no heading of ours.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  testWidgets('every example the source published is a row', (tester) async {
    await pumpChrome(
      tester,
      CatalogSearchExamples(
        examples: const ['whales', 'austen', 'les misérables'],
        onExampleTap: (_) {},
      ),
    );

    expect(find.text('whales'), findsOneWidget);
    expect(find.text('austen'), findsOneWidget);
    expect(find.text('les misérables'), findsOneWidget);
  });

  testWidgets('a tapped example is run as the source wrote it', (tester) async {
    final run = <String>[];
    await pumpChrome(
      tester,
      CatalogSearchExamples(
        examples: const ['les misérables'],
        onExampleTap: run.add,
      ),
    );

    await tester.tap(find.text('les misérables'));
    expect(run, ['les misérables']);
  });

  testWidgets('a source that published none draws nothing', (tester) async {
    await pumpChrome(
      tester,
      CatalogSearchExamples(examples: const [], onExampleTap: (_) {}),
    );

    expect(find.byType(CatalogSearchExamples), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });
}
