// Ported from fablum's catalog_filter_acceptance_test.dart: answer both
// questions, empty the list, and drop the answer that narrowed last.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_feed_builders.dart';
import 'acceptance_catalog_harness.dart';

void main() {
  const narrowing = CatalogCapabilities(
    sourceDialect: 'test',
    primaryWayIn: popularUrl,
    languageQueryToken: 'lang',
    languageCodes: ['en', 'fr'],
    kinds: {'epub', 'audiobook'},
    kindQueryTokens: {'epub': 'epub', 'audiobook': 'audio'},
    kindsAreRecorded: true,
  );

  FakeCatalogSource narrowingSource() {
    final source = acceptanceSource(
      capabilities: narrowing,
      items: [
        acceptanceItem('1', language: 'en'),
        acceptanceItem('2', language: 'fr', type: 'application/audiobook+zip'),
      ],
    );
    // Every narrowed address answers nothing: the two answers together hold
    // each of the things asked for and nothing that is both.
    return source..fallback = catalogFeed(title: 'Popular');
  }

  testWidgets('a source that answers both questions draws both pills', (
    tester,
  ) async {
    await openCatalog(tester, source: narrowingSource());

    expect(find.text('Any language'), findsOneWidget);
    expect(find.text('Anything'), findsOneWidget);
  });

  testWidgets('a source that narrows nothing draws no pills', (tester) async {
    await openCatalog(tester, source: acceptanceSource());

    expect(find.text('Any language'), findsNothing);
    expect(find.text('Anything'), findsNothing);
  });

  testWidgets('answering a question re-asks the list with it composed in', (
    tester,
  ) async {
    final source = narrowingSource();
    await openCatalog(tester, source: source);

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();

    // The picker's row is the language's name; the address is the source's
    // own spelling, from its own record: the token and the code, in the
    // query parameter it documents.
    expect(source.requested.last, contains('query=langfr'));
  });

  testWidgets('both answers together empty the list, and it says why', (
    tester,
  ) async {
    await openCatalog(tester, source: narrowingSource());

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EPUB').last);
    await tester.pumpAndSettle();

    expect(find.text('No EPUB in French'), findsOneWidget);
    expect(find.text('Drop the kind'), findsOneWidget);
  });

  testWidgets('dropping the last answer puts the list back', (tester) async {
    await openCatalog(tester, source: narrowingSource());

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EPUB').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Drop the kind'));
    await tester.pumpAndSettle();

    expect(find.text('No EPUB in French'), findsNothing);
  });

  testWidgets('dropping every answer costs no request at all', (tester) async {
    final source = narrowingSource();
    await openCatalog(tester, source: source);

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();
    final asked = source.requested.length;

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Back to the source's own front page, which was fetched once per open.
    expect(source.requested.length, asked);
  });
}
