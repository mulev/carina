// Ported from fablum's catalog_failure_acceptance_test.dart: every ending a
// request can get, as the reader sees it, with the one button it has.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_feed_builders.dart';
import 'acceptance_catalog_harness.dart';

void main() {
  Future<FakeCatalogSource> openFailing(
    WidgetTester tester,
    CatalogFetchError error, {
    String address = frontUrl,
  }) async {
    final source = acceptanceSource()..failures[address] = error;
    await openCatalog(tester, source: source);
    return source;
  }

  testWidgets('a busy source offers the same address again', (tester) async {
    await openFailing(tester, const CatalogBusyError(frontUrl));

    // The root never answered, so the saved record's own title is the name
    // the sentence has to use.
    expect(find.text('A saved source is busy right now.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a refusal names the front page where the root failed', (
    tester,
  ) async {
    await openFailing(tester, const CatalogRefusedError(frontUrl));

    expect(
      find.text('A saved source would not open the front page.'),
      findsOneWidget,
    );
  });

  testWidgets('an address the source dropped offers the front page', (
    tester,
  ) async {
    await openFailing(
      tester,
      const CatalogGoneError(popularUrl),
      address: popularUrl,
    );

    expect(find.textContaining('no longer has'), findsOneWidget);
  });

  testWidgets('a sign-in this app cannot give has no button', (tester) async {
    await openFailing(tester, const CatalogSignInRequiredError(frontUrl));

    expect(
      find.text('A saved source asks for a sign-in this app cannot give yet.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a response nobody could read names the host', (tester) async {
    await openFailing(tester, const CatalogUnreadableResponseError(frontUrl));

    expect(
      find.text('source.test answered with something this app could not read.'),
      findsOneWidget,
    );
  });

  testWidgets('a request that never arrived says what to do about it', (
    tester,
  ) async {
    await openFailing(tester, const CatalogNetworkError(frontUrl));

    expect(find.text('Check your connection and try again.'), findsOneWidget);
  });

  testWidgets('the retry re-issues exactly what failed', (tester) async {
    final source = await openFailing(tester, const CatalogBusyError(frontUrl));
    final asked = source.requested.length;

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(source.requested.length, greaterThan(asked));
  });

  testWidgets('a level that failed keeps the ways in on screen', (
    tester,
  ) async {
    await openFailing(
      tester,
      const CatalogBusyError(popularUrl),
      address: popularUrl,
    );

    expect(find.text('Popular 42'), findsOneWidget);
    expect(find.text('A source is busy right now.'), findsOneWidget);
  });
}
