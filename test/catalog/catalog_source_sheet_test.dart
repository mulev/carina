// Ported from fablum's opds_feed_list_sheet_test.dart: the saved-source list
// in sheet chrome, for a host with nothing to anchor a menu to.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  const records = [
    CatalogSourceRecord(
      id: '1',
      title: 'A source',
      address: 'https://source.test/front',
      isSelected: true,
    ),
    CatalogSourceRecord(
      id: '2',
      title: 'Another source',
      address: 'https://other.test/front',
    ),
  ];

  Future<Future<CatalogSourceRecord?>> openSheet(WidgetTester tester) async {
    late BuildContext context;
    await pumpChrome(
      tester,
      Builder(
        builder: (inner) {
          context = inner;
          return const SizedBox.expand();
        },
      ),
    );
    final chosen = CatalogSourceSheet.show(
      context: context,
      records: ValueNotifier(records),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return chosen;
  }

  testWidgets('the sheet is headed by carina\'s own word for the list', (
    tester,
  ) async {
    final chosen = await openSheet(tester);

    expect(find.text('Catalogs'), findsOneWidget);
    expect(find.text('A source'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(milliseconds: 300));
    unawaited(chosen);
  });

  testWidgets('choosing a row pops the sheet with it', (tester) async {
    final chosen = await openSheet(tester);

    await tester.tap(find.text('Another source'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect((await chosen)?.id, '2');
  });

  testWidgets('a dismissed sheet answers nothing', (tester) async {
    final chosen = await openSheet(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(await chosen, isNull);
  });
}
