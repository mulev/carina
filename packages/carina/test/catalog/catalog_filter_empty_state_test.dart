// Ported from fablum's opds_filter_empty_state_test.dart: the screen names the
// two answers that emptied the list and offers back the one given last.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  Future<({int language, int kind})> pumpEmptyState(
    WidgetTester tester,
    CatalogFilterNarrowing lastNarrowed,
  ) async {
    var language = 0;
    var kind = 0;
    await pumpChrome(
      tester,
      CatalogFilterEmptyState(
        sourceName: 'A source',
        kindLabel: 'Audiobook',
        languageName: 'French',
        lastNarrowed: lastNarrowed,
        onDropLanguage: () => language++,
        onDropKind: () => kind++,
      ),
    );
    return (language: language, kind: kind);
  }

  testWidgets('it names both answers', (tester) async {
    await pumpEmptyState(tester, CatalogFilterNarrowing.language);

    expect(find.text('No Audiobook in French'), findsOneWidget);
    expect(
      find.text(
        'A source has Audiobook, and it has French items. '
        'It has none that are both.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the answer given last is the one offered back', (tester) async {
    await pumpEmptyState(tester, CatalogFilterNarrowing.language);
    expect(find.text('Drop the language'), findsOneWidget);
    expect(find.text('Drop the kind'), findsNothing);

    await pumpEmptyState(tester, CatalogFilterNarrowing.kind);
    expect(find.text('Drop the kind'), findsOneWidget);
    expect(find.text('Drop the language'), findsNothing);
  });

  testWidgets('a tie offers the language, which narrows harder', (
    tester,
  ) async {
    await pumpEmptyState(tester, CatalogFilterNarrowing.none);

    expect(find.text('Drop the language'), findsOneWidget);
  });

  testWidgets('the button drops exactly the answer it names', (tester) async {
    var dropped = 0;
    await pumpChrome(
      tester,
      CatalogFilterEmptyState(
        sourceName: 'A source',
        kindLabel: 'Audiobook',
        languageName: 'French',
        lastNarrowed: CatalogFilterNarrowing.kind,
        onDropLanguage: () => fail('the kind was answered last'),
        onDropKind: () => dropped++,
      ),
    );

    await tester.tap(find.text('Drop the kind'));
    expect(dropped, 1);
  });
}
