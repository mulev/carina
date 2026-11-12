import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_item.dart';

void main() {
  group('CollectionView', () {
    // Pumped through CollectionGrid: the base is abstract, and every case here
    // is about the cell, not the layout.
    final items = [
      testItem(id: 'a', title: 'Alpha'),
      testItem(id: 'b', title: 'Beta'),
      testItem(id: 'c', title: 'Gamma'),
    ];

    List<ItemAction> noActions(TestItem item) => const [];

    // One stable tree across pumps, so didUpdateWidget runs instead of the
    // whole subtree remounting on a fresh key.
    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(body: child),
      ),
    );

    final scrim = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox &&
          widget.color ==
              CarinaColorScheme.light.primary.withValues(alpha: 0.24),
    );
    final badge = find.byIcon(CupertinoIcons.checkmark_circle_fill);

    Finder tileOf(String title) => find.byWidgetPredicate(
      (widget) => widget is CarinaItemTile && widget.title == title,
    );

    testWidgets('an empty collection renders the empty state', (tester) async {
      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: const [],
          actions: noActions,
          onOpen: (_) {},
          emptyState: const Text('Nothing here'),
        ),
      );

      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.byType(GridView), findsNothing);
    });

    testWidgets('an empty collection with no empty state renders nothing', (
      tester,
    ) async {
      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: const [],
          actions: noActions,
          onOpen: (_) {},
        ),
      );

      expect(find.byType(GridView), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('placeholders render before the items, in order', (
      tester,
    ) async {
      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: items,
          actions: noActions,
          onOpen: (_) {},
          placeholders: const [Text('P1'), Text('P2')],
        ),
      );

      final p1 = tester.getTopLeft(find.text('P1')).dx;
      final p2 = tester.getTopLeft(find.text('P2')).dx;
      final first = tester.getTopLeft(find.text('Alpha')).dx;

      expect(p1, lessThan(p2));
      expect(p2, lessThan(first));
    });

    testWidgets('a tap outside edit mode opens that item', (tester) async {
      TestItem? opened;
      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: items,
          actions: noActions,
          onOpen: (item) => opened = item,
        ),
      );

      await tester.tap(tileOf('Beta'));
      await tester.pump();

      expect(opened?.id, 'b');
    });

    testWidgets('in edit mode a tap selects instead of opening', (
      tester,
    ) async {
      final selection = CollectionSelection()..toggleEditing();
      addTearDown(selection.dispose);
      var opens = 0;

      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: items,
          actions: noActions,
          onOpen: (_) => opens++,
          selection: selection,
        ),
      );

      // Centre of the cell, which is cover in both modes — edit mode swaps
      // the title line for a TextField that would swallow the tap.
      await tester.tap(tileOf('Beta'));
      await tester.pump();

      expect(opens, 0);
      expect(selection.selectedIds, {'b'});
    });

    testWidgets('edit mode stands the long-press menu down', (tester) async {
      final selection = CollectionSelection();
      addTearDown(selection.dispose);

      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: items,
          actions: (item) => [ItemAction(label: 'Water', onInvoke: () {})],
          onOpen: (_) {},
          selection: selection,
        ),
      );
      expect(find.byType(CupertinoContextMenu), findsNWidgets(3));

      selection.toggleEditing();
      await tester.pump();

      expect(find.byType(CupertinoContextMenu), findsNothing);
    });

    testWidgets('a selected cell draws the scrim and the badge', (
      tester,
    ) async {
      final selection = CollectionSelection()..toggleEditing();
      addTearDown(selection.dispose);

      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: items,
          actions: noActions,
          onOpen: (_) {},
          selection: selection,
        ),
      );
      expect(scrim, findsNothing);
      expect(badge, findsNothing);

      selection.toggle('a');
      await tester.pump();

      expect(scrim, findsOneWidget);
      expect(badge, findsOneWidget);

      selection.exit();
      await tester.pump();

      expect(scrim, findsNothing);
      expect(badge, findsNothing);
    });

    testWidgets('firstCellKey measures the first cell and no other', (
      tester,
    ) async {
      final anchor = GlobalKey();

      await pump(
        tester,
        CollectionGrid<TestItem>(
          key: const ValueKey('grid'),
          items: items,
          actions: (item) => [ItemAction(label: 'Water', onInvoke: () {})],
          onOpen: (_) {},
          firstCellKey: anchor,
        ),
      );

      expect(find.byKey(anchor), findsOneWidget);
      expect(
        tester.getRect(find.byKey(anchor)),
        tester.getRect(find.byType(CupertinoContextMenu).first),
      );
    });

    testWidgets('firstCellKey keys the first item, not a placeholder', (
      tester,
    ) async {
      final anchor = GlobalKey();

      await pump(
        tester,
        CollectionGrid<TestItem>(
          key: const ValueKey('grid'),
          items: items,
          actions: (item) => [ItemAction(label: 'Water', onInvoke: () {})],
          onOpen: (_) {},
          placeholders: const [SizedBox(key: Key('in-flight'))],
          firstCellKey: anchor,
        ),
      );

      expect(find.byKey(anchor), findsOneWidget);
      expect(
        tester.getRect(find.byKey(anchor)),
        tester.getRect(tileOf('Alpha')),
      );
      expect(
        tester.getRect(find.byKey(anchor)),
        isNot(tester.getRect(find.byKey(const Key('in-flight')))),
      );
    });

    testWidgets('edit mode takes the anchor off the cell', (tester) async {
      final anchor = GlobalKey();
      final selection = CollectionSelection();
      addTearDown(selection.dispose);

      await pump(
        tester,
        CollectionGrid<TestItem>(
          key: const ValueKey('grid'),
          items: items,
          actions: (item) => [ItemAction(label: 'Water', onInvoke: () {})],
          onOpen: (_) {},
          selection: selection,
          firstCellKey: anchor,
        ),
      );

      expect(find.byKey(anchor), findsOneWidget);

      selection.toggleEditing();
      await tester.pump();

      expect(find.byKey(anchor), findsNothing);
    });

    testWidgets('swapping the selection instance rewires the listener', (
      tester,
    ) async {
      final first = CollectionSelection()..toggleEditing();
      final second = CollectionSelection()..toggleEditing();
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      CollectionGrid<TestItem> gridWith(CollectionSelection selection) =>
          CollectionGrid<TestItem>(
            items: items,
            actions: noActions,
            onOpen: (_) {},
            selection: selection,
          );

      await pump(tester, gridWith(first));
      await pump(tester, gridWith(second));

      second.toggle('a');
      await tester.pump();
      expect(scrim, findsOneWidget);

      // The old instance is no longer listened to: its notification must not
      // reach the view, and nothing it selected may be drawn.
      first.toggle('b');
      await tester.pump();
      expect(scrim, findsOneWidget);
    });

    testWidgets('no onRefresh renders no RefreshIndicator', (tester) async {
      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: items,
          actions: noActions,
          onOpen: (_) {},
        ),
      );

      expect(find.byType(RefreshIndicator), findsNothing);
    });

    testWidgets('a pull invokes onRefresh', (tester) async {
      var refreshes = 0;
      await pump(
        tester,
        CollectionGrid<TestItem>(
          items: [
            for (var i = 0; i < 12; i++) testItem(id: '$i', title: 'Item $i'),
          ],
          actions: noActions,
          onOpen: (_) {},
          onRefresh: () async => refreshes++,
        ),
      );

      expect(find.byType(RefreshIndicator), findsOneWidget);

      await tester.fling(find.byType(GridView), const Offset(0, 400), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(refreshes, 1);
    });
  });
}
