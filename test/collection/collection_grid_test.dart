import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pinned_window.dart';
import '../helpers/test_item.dart';

void main() {
  group('CollectionGrid', () {
    final items = [
      for (var i = 0; i < 6; i++) testItem(id: '$i', title: 'Item $i'),
    ];

    List<ItemAction> noActions(TestItem item) => const [];

    Future<void> pump(WidgetTester tester, {CollectionSelection? selection}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: CarinaTheme.light(),
            home: Scaffold(
              body: CollectionGrid<TestItem>(
                items: items,
                actions: noActions,
                onOpen: (_) {},
                selection: selection,
              ),
            ),
          ),
        );

    /// Cells sharing the topmost row's offset.
    int cellsInFirstRow(WidgetTester tester) {
      final tops = tester
          .widgetList<CarinaItemTile>(find.byType(CarinaItemTile))
          .map((tile) => tester.getTopLeft(find.byWidget(tile)).dy)
          .toList();
      final first = tops.reduce((a, b) => a < b ? a : b);
      return tops.where((dy) => dy == first).length;
    }

    testWidgets('a narrow window lays fewer cells per row than a wide one', (
      tester,
    ) async {
      pinWindow(const Size(328, 900));
      await pump(tester);
      final narrow = cellsInFirstRow(tester);

      pinWindow(const Size(802, 900));
      await pump(tester);
      final wide = cellsInFirstRow(tester);

      // The arithmetic is the layout facet's; this asserts the wiring.
      expect(narrow, lessThan(wide));
      expect(narrow, tileColumnCount(328));
      expect(wide, tileColumnCount(802));
    });

    testWidgets('the cell extent follows the tile edit-mode strip', (
      tester,
    ) async {
      final selection = CollectionSelection();
      addTearDown(selection.dispose);
      pinWindow(const Size(802, 900));

      await pump(tester, selection: selection);
      final browse = tester.getSize(find.byType(CarinaItemTile).first).height;

      selection.toggleEditing();
      await tester.pump();
      final editing = tester.getSize(find.byType(CarinaItemTile).first).height;

      expect(editing, isNot(browse));
    });

    testWidgets('cells hold item tiles', (tester) async {
      pinWindow(const Size(802, 900));
      await pump(tester);

      expect(find.byType(CarinaItemTile), findsWidgets);
      expect(find.byType(CarinaItemRow), findsNothing);
    });
  });
}
