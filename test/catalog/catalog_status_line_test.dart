// Ported from fablum's opds_status_line_test.dart. The grammar is asserted
// without mounting anything; one widget case covers the live region.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  group('what one line says', () {
    testWidgets('a way in names itself and whose order it is in', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec(
        kind: CatalogListKind.wayIn,
        subject: 'Popular',
      );

      expect(spec.text(l10n), "Popular · the catalog's own order");
    });

    testWidgets('a crumb names the count the source wrote, verbatim', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec(
        kind: CatalogListKind.crumb,
        subject: 'Austen, Jane',
        sourceCount: '42 items',
      );

      expect(spec.text(l10n), 'Austen, Jane · 42 items');
    });

    testWidgets('a crumb the source wrote no count for is its own title', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec(
        kind: CatalogListKind.crumb,
        subject: 'Austen, Jane',
      );

      expect(spec.text(l10n), 'Austen, Jane');
    });

    testWidgets('a search names the query and nothing it did not count', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec(
        kind: CatalogListKind.search,
        subject: 'whales',
      );

      expect(spec.text(l10n), 'Results for “whales”');
    });

    testWidgets('a source that narrowed by language says so in its own name', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec(
        kind: CatalogListKind.wayIn,
        subject: 'Popular',
        sourceName: 'A source',
        sourceLanguage: 'French',
      );

      expect(spec.text(l10n), "A source's French items in Popular");
    });

    testWidgets('the app\'s own narrowing is appended, never substituted', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec(
        kind: CatalogListKind.wayIn,
        subject: 'Popular',
        shownCount: 3,
        totalCount: 25,
      );

      expect(spec.text(l10n), 'Popular · 3 of the 25 on this screen');
    });

    testWidgets('a grouped list reads no list-kind branch at all', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec.grouped(count: 12, axis: 'Subject');

      expect(spec.text(l10n), 'The 12 items on this screen, by Subject');
    });

    testWidgets('one item grouped is the singular sentence', (tester) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec.grouped(count: 1, axis: 'Author');

      expect(spec.text(l10n), 'The item on this screen, by Author');
    });

    testWidgets('a source that narrows nothing has one sentence of its own', (
      tester,
    ) async {
      final l10n = await englishStrings(tester);
      const spec = CatalogStatusLineSpec(
        kind: CatalogListKind.wayIn,
        subject: 'Popular',
        nothingToNarrow: true,
      );

      expect(
        spec.text(l10n),
        'One language, one kind: this catalog says so itself.',
      );
    });
  });

  testWidgets('the line announces itself when its words arrive', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      const CatalogStatusLine(
        spec: CatalogStatusLineSpec(
          kind: CatalogListKind.wayIn,
          subject: 'Popular',
        ),
      ),
    );

    expect(find.text("Popular · the catalog's own order"), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(CatalogStatusLine)),
      containsSemantics(isLiveRegion: true),
    );
  });

  testWidgets('a line with nothing to say still holds its height', (
    tester,
  ) async {
    await pumpChrome(tester, const CatalogStatusLine(spec: null));

    expect(find.byType(CatalogStatusLine), findsOneWidget);
    expect(tester.getSize(find.byType(CatalogStatusLine)).height, isPositive);
  });
}
