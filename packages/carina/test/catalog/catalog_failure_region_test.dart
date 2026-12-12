// Ported from fablum's opds_failure_region_test.dart: one case per ending,
// and the one question that decides whether an ending has a button at all.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  const url = 'https://source.test/shelf';

  Future<void> pumpRegion(
    WidgetTester tester,
    CatalogFetchError error, {
    String? what = 'Popular',
    void Function()? onRetry,
    void Function()? onBackToFrontPage,
  }) => pumpChrome(
    tester,
    CatalogFailureRegion(
      error: error,
      sourceName: 'A source',
      what: what,
      onRetry: onRetry,
      onBackToFrontPage: onBackToFrontPage,
    ),
  );

  testWidgets('a busy source names itself and offers the same address', (
    tester,
  ) async {
    await pumpRegion(tester, const CatalogBusyError(url), onRetry: () {});

    expect(find.text('A source is busy right now.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a refusal names what would not open', (tester) async {
    await pumpRegion(tester, const CatalogRefusedError(url), onRetry: () {});

    expect(find.text('A source would not open Popular.'), findsOneWidget);
  });

  testWidgets('an address the source dropped offers the front page', (
    tester,
  ) async {
    await pumpRegion(
      tester,
      const CatalogGoneError(url),
      onBackToFrontPage: () {},
      onRetry: () => fail('a retry cannot change a gone address'),
    );

    expect(find.text('A source no longer has Popular.'), findsOneWidget);
    expect(find.text('Back to the front page'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a sign-in this app cannot give has no button at all', (
    tester,
  ) async {
    await pumpRegion(
      tester,
      const CatalogSignInRequiredError(url),
      onRetry: () {},
      onBackToFrontPage: () {},
    );

    expect(
      find.text('A source asks for a sign-in this app cannot give yet.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Back to the front page'), findsNothing);
  });

  testWidgets('a response nobody could read names the host', (tester) async {
    await pumpRegion(
      tester,
      const CatalogUnreadableResponseError(url),
      onRetry: () {},
    );

    expect(
      find.text('source.test answered with something this app could not read.'),
      findsOneWidget,
    );
  });

  testWidgets('a request that never arrived says so without a name', (
    tester,
  ) async {
    await pumpRegion(tester, const CatalogNetworkError(url), onRetry: () {});

    expect(find.text('Check your connection and try again.'), findsOneWidget);
  });

  testWidgets('a failed front page calls itself the front page', (
    tester,
  ) async {
    await pumpRegion(
      tester,
      const CatalogRefusedError(url),
      what: null,
      onRetry: () {},
    );

    expect(
      find.text('A source would not open the front page.'),
      findsOneWidget,
    );
  });

  testWidgets('an ending whose host offered no callback shows no button', (
    tester,
  ) async {
    await pumpRegion(tester, const CatalogBusyError(url));

    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('the retry re-issues the request that failed', (tester) async {
    var retried = 0;
    await pumpRegion(
      tester,
      const CatalogBusyError(url),
      onRetry: () => retried++,
    );

    await tester.tap(find.text('Try again'));
    expect(retried, 1);
  });

  testWidgets('the sentence is the same one a debug surface would show', (
    tester,
  ) async {
    final l10n = await englishStrings(tester);

    expect(
      catalogFailureSentence(
        const CatalogBusyError(url),
        l10n,
        sourceName: 'A source',
      ),
      'A source is busy right now.',
    );
  });
}
