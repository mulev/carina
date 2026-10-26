// Ported from fablum's opds_grouped_entry_list_test.dart: the chips, the
// headings and the one next-page trigger a grouped list has.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry row(String id, {String? subject}) => catalogEntry(
    id: id,
    title: 'Item $id',
    subjects: [if (subject != null) catalogSubject(subject)],
    links: [catalogLink(href: '/$id.epub')],
  );

  Future<List<CatalogGroupAxis>> pumpGroups(
    WidgetTester tester, {
    List<CatalogEntryGroup>? groups,
    CatalogGroupAxis axis = CatalogGroupAxis.subject,
    List<CatalogGroupAxis> offered = const [
      CatalogGroupAxis.subject,
      CatalogGroupAxis.author,
    ],
    VoidCallback? onLoadMore,
    bool isLoadingNextPage = false,
  }) async {
    final chosen = <CatalogGroupAxis>[];
    await pumpChrome(
      tester,
      CatalogGroupedEntryList(
        groups:
            groups ??
            [
              CatalogEntryGroup(
                key: 'Fiction',
                entries: [row('1', subject: 'Fiction')],
              ),
              CatalogEntryGroup(key: null, entries: [row('2')]),
            ],
        axis: axis,
        offeredAxes: offered,
        onAxisSelected: chosen.add,
        buildRow: (entry) => Text(entry.title),
        padding: EdgeInsets.zero,
        onLoadMore: onLoadMore,
        isLoadingNextPage: isLoadingNextPage,
      ),
    );
    return chosen;
  }

  testWidgets('every offered axis is a chip', (tester) async {
    await pumpGroups(tester);

    expect(find.text('Subject'), findsOneWidget);
    expect(find.text('Author'), findsOneWidget);
    expect(find.text('Language'), findsNothing);
  });

  testWidgets('a heading carries the source\'s own key and its count', (
    tester,
  ) async {
    await pumpGroups(tester);

    expect(find.text('Fiction · 1'), findsOneWidget);
  });

  testWidgets('the rows that carry no key land under one heading of ours', (
    tester,
  ) async {
    await pumpGroups(tester);

    expect(find.text('Everything else · 1'), findsOneWidget);
  });

  testWidgets('a language group is named in the reader\'s own language', (
    tester,
  ) async {
    await pumpGroups(
      tester,
      axis: CatalogGroupAxis.language,
      offered: [CatalogGroupAxis.language],
      groups: [
        CatalogEntryGroup(key: 'fr', entries: [row('1')]),
      ],
    );

    // No `LocaleNames` delegate is registered here, so the code itself is the
    // fallback — which is the rule, not an accident.
    expect(find.text('fr · 1'), findsOneWidget);
  });

  testWidgets('tapping a chip asks for that axis', (tester) async {
    final chosen = await pumpGroups(tester);

    await tester.tap(find.text('Author'));
    expect(chosen, [CatalogGroupAxis.author]);
  });

  testWidgets('the chosen axis is announced as selected', (tester) async {
    await pumpGroups(tester);

    expect(
      tester.getSemantics(find.text('Subject')),
      containsSemantics(isSelected: true),
    );
  });

  testWidgets('a page in flight draws one spinner at the foot', (tester) async {
    await pumpGroups(tester, isLoadingNextPage: true);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('the last row is what asks for the next page', (tester) async {
    var asked = 0;
    await pumpGroups(tester, onLoadMore: () => asked++);
    await tester.pump();

    expect(asked, greaterThan(0));
  });
}
