// Ported from fablum's opds_filter_picker_sheet_test.dart, including the case
// that is the reason the donor replaced a wheel with a list: scrolling fires
// nothing. A regression here is a request per settle, so it stays.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  const options = [
    CatalogFilterOption<String>(value: null, label: 'Any language'),
    CatalogFilterOption<String>(value: 'en', label: 'English'),
    CatalogFilterOption<String>(value: 'fr', label: 'French'),
    CatalogFilterOption<String>(value: 'de', label: 'German'),
  ];

  Future<({Future<CatalogFilterOption<String>?> chosen})> openSheet(
    WidgetTester tester, {
    String? selected,
    String? footnote,
    int openOnIndex = 0,
  }) async {
    late BuildContext sheetContext;
    await pumpChrome(
      tester,
      Builder(
        builder: (context) {
          sheetContext = context;
          return const SizedBox.expand();
        },
      ),
    );
    final chosen = CatalogFilterPickerSheet.show<String>(
      context: sheetContext,
      header: 'A source answers this itself.',
      options: options,
      selected: selected,
      footnote: footnote,
      openOnIndex: openOnIndex,
    );
    await tester.pumpAndSettle();
    return (chosen: chosen);
  }

  testWidgets('every answer the source offers is a row', (tester) async {
    final sheet = await openSheet(tester);

    expect(find.text('Any language'), findsOneWidget);
    expect(find.text('French'), findsOneWidget);

    await tester.tap(find.text('French'));
    await tester.pumpAndSettle();
    expect((await sheet.chosen)?.value, 'fr');
  });

  testWidgets('scrolling the list answers nothing at all', (tester) async {
    final sheet = await openSheet(tester);

    await tester.drag(find.text('English'), const Offset(0, -80));
    await tester.pumpAndSettle();

    // The sheet is still up and nothing has been returned: a wheel would have
    // fired on every settle.
    expect(find.text('French'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(await sheet.chosen, isNull);
  });

  testWidgets('the no-narrowing row is an answer, not a dismissal', (
    tester,
  ) async {
    final sheet = await openSheet(tester, selected: 'fr');

    await tester.tap(find.text('Any language'));
    await tester.pumpAndSettle();

    final option = await sheet.chosen;
    expect(option, isNotNull);
    expect(option!.value, isNull);
  });

  testWidgets('a dismissed sheet returns nothing', (tester) async {
    final sheet = await openSheet(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(await sheet.chosen, isNull);
  });

  testWidgets('the answer in force is ticked', (tester) async {
    await openSheet(tester, selected: 'fr');

    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });

  testWidgets('a footnote the app supplied is drawn under the list', (
    tester,
  ) async {
    await openSheet(tester, footnote: 'This source has no PDFs.');

    expect(find.text('This source has no PDFs.'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });

  testWidgets('the header says which mechanism will answer', (tester) async {
    await openSheet(tester);

    expect(find.text('A source answers this itself.'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });
}
