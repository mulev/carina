// Ported from fablum's opds_filter_pill_row_test.dart: which pills a source's
// offer draws, and what the picker's return value does.
import 'package:carina/catalog.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogFilterOffer offerOf({
    List<String> languages = const ['en', 'fr'],
    List<String> kinds = const ['epub', 'audiobook'],
    bool sourceAnswers = true,
  }) => CatalogFilterOffer.from(
    capabilities: CatalogCapabilities(
      sourceDialect: 'test',
      languageQueryToken: sourceAnswers ? 'lang' : null,
      languageCodes: languages,
      kinds: kinds.toSet(),
      kindQueryTokens: sourceAnswers
          ? {for (final kind in kinds) kind: kind}
          : const {},
      kindsAreRecorded: true,
    ),
    entries: [
      for (final kind in kinds)
        catalogEntry(
          id: kind,
          links: [catalogLink(href: '/$kind', type: 'application/$kind+zip')],
        ),
    ],
    kinds: fablumKinds,
    kindsOf: donorKindsOf,
  );

  Future<({List<String?> languages, List<ItemKind?> kinds})> pumpRow(
    WidgetTester tester, {
    CatalogFilterOffer? offer,
    String? languageAnswer,
    ItemKind? kindAnswer,
    String? kindFootnote,
  }) async {
    final languages = <String?>[];
    final kinds = <ItemKind?>[];
    await pumpChrome(
      tester,
      CatalogFilterPillRow(
        offer: offer ?? offerOf(),
        sourceTitle: 'A source',
        languageAnswer: languageAnswer,
        kindAnswer: kindAnswer,
        kindFootnote: kindFootnote,
        onLanguageChanged: languages.add,
        onKindChanged: kinds.add,
      ),
    );
    return (languages: languages, kinds: kinds);
  }

  testWidgets('a source that answers both questions draws both pills', (
    tester,
  ) async {
    await pumpRow(tester);

    expect(find.text('Any language'), findsOneWidget);
    expect(find.text('Anything'), findsOneWidget);
  });

  testWidgets('a source with one language draws no language pill', (
    tester,
  ) async {
    await pumpRow(tester, offer: offerOf(languages: ['en']));

    expect(find.text('Any language'), findsNothing);
  });

  testWidgets('an answered language pill reads the language\'s name', (
    tester,
  ) async {
    // No `LocaleNames` delegate here, as on a screen an app mounts on its own
    // synchronous list: the name still comes from the table the catalog's own
    // entries are parsed against, never the bare code.
    await pumpRow(tester, languageAnswer: 'fr');

    expect(find.text('Language · French'), findsOneWidget);
  });

  testWidgets('the language picker lists names, not codes', (tester) async {
    final recorded = await pumpRow(tester);

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('French').last);
    await tester.pumpAndSettle();

    expect(recorded.languages, ['fr']);
  });

  testWidgets('an answered kind pill reads the app\'s own word', (
    tester,
  ) async {
    await pumpRow(tester, kindAnswer: audiobookKind);

    expect(find.text('Kind · Audiobook'), findsOneWidget);
  });

  testWidgets('dropping an answer reports null', (tester) async {
    final recorded = await pumpRow(tester, kindAnswer: audiobookKind);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(recorded.kinds, [null]);
  });

  testWidgets('the picker\'s row is what answers the question', (tester) async {
    final recorded = await pumpRow(tester);

    await tester.tap(find.text('Anything'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Audiobook').last);
    await tester.pumpAndSettle();

    expect(recorded.kinds.single?.id, 'audiobook');
  });

  testWidgets('a dismissed picker answers nothing', (tester) async {
    final recorded = await pumpRow(tester);

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(recorded.languages, isEmpty);
  });

  testWidgets('the header names the source where the source answers', (
    tester,
  ) async {
    await pumpRow(tester);

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'A source answers this itself, so the whole catalog is narrowed.',
      ),
      findsOneWidget,
    );

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });

  testWidgets('the header names the app where the app narrows', (tester) async {
    await pumpRow(tester, offer: offerOf(sourceAnswers: false));

    await tester.tap(find.text('Anything'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This app narrows the items on this screen. '
        'The rest of the catalog is unchanged.',
      ),
      findsOneWidget,
    );

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });

  testWidgets('the app\'s own footnote reaches the kind picker', (
    tester,
  ) async {
    await pumpRow(tester, kindFootnote: 'This source has no PDFs.');

    await tester.tap(find.text('Anything'));
    await tester.pumpAndSettle();

    expect(find.text('This source has no PDFs.'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });
}
