import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pinned_window.dart';
import '../helpers/test_item.dart';

void main() {
  group('CollectionList', () {
    final items = [
      testItem(id: 'a', title: 'Alpha'),
      testItem(id: 'b', title: 'Beta'),
      testItem(id: 'c', title: 'Gamma'),
    ];

    List<ItemAction> noActions(TestItem item) => const [];

    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: CollectionList<TestItem>(
            items: items,
            actions: noActions,
            onOpen: (_) {},
          ),
        ),
      ),
    );

    testWidgets('lays one cell per row at any width', (tester) async {
      for (final width in [328.0, 802.0]) {
        pinWindow(Size(width, 900));
        await pump(tester);

        final tops = tester
            .widgetList<CarinaItemRow>(find.byType(CarinaItemRow))
            .map((row) => tester.getTopLeft(find.byWidget(row)).dy)
            .toList();

        expect(tops, hasLength(3), reason: 'at ${width}dp');
        expect(tops.toSet(), hasLength(3), reason: 'at ${width}dp');
      }
    });

    testWidgets('cells hold item rows', (tester) async {
      pinWindow(const Size(802, 900));
      await pump(tester);

      expect(find.byType(CarinaItemRow), findsNWidgets(3));
      expect(find.byType(CarinaItemTile), findsNothing);
    });

    testWidgets('a separator sits between rows and not after the last', (
      tester,
    ) async {
      pinWindow(const Size(802, 900));
      await pump(tester);

      final gaps = find.byWidgetPredicate(
        (widget) =>
            widget is SizedBox &&
            widget.height == CarinaSpacing.sm &&
            widget.width == null &&
            widget.child == null,
      );
      final insideRows = find.descendant(
        of: find.byType(CarinaItemRow),
        matching: gaps,
      );

      expect(
        gaps.evaluate().length - insideRows.evaluate().length,
        2,
        reason: 'three rows leave two separators',
      );
    });
  });
}
