import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_item.dart';

void main() {
  final catalogue = [
    testItem(id: 'a', title: 'Alpha'),
    testItem(id: 'b', title: 'Beta'),
    testItem(id: 'c', title: 'Gamma'),
  ];

  Finder tileOf(String title) => find.byWidgetPredicate(
    (widget) => widget is CarinaItemTile && widget.title == title,
  );

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light(),
      home: Scaffold(body: child),
    ),
  );

  testWidgets('a long press deletes through the app callback', (tester) async {
    final remaining = [...catalogue];
    final deleted = <String>[];

    await pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => CollectionGrid<TestItem>(
          items: remaining,
          onOpen: (_) {},
          actions: (item) => [
            ItemAction.delete(
              onInvoke: () => setState(() {
                deleted.add(item.id);
                remaining.removeWhere((other) => other.id == item.id);
              }),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(CarinaItemTile), findsNWidgets(3));

    // The menu opens while the finger is still down, then the route arrives.
    final press = await tester.startGesture(tester.getCenter(tileOf('Beta')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    await press.up();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(deleted, ['b']);
    expect(find.byType(CarinaItemTile), findsNWidgets(2));
    expect(tileOf('Beta'), findsNothing);
  });

  testWidgets('a multi-selection invokes one composed row', (tester) async {
    final selection = CollectionSelection()..toggleEditing();
    addTearDown(selection.dispose);
    final ran = <String>[];

    List<ItemAction> actionsFor(TestItem item) => [
      ItemAction.delete(
        onInvoke: () {
          ran.add(item.id);
          selection.forget(item.id);
        },
      ),
    ];

    await pump(
      tester,
      CollectionGrid<TestItem>(
        items: catalogue,
        onOpen: (_) {},
        actions: actionsFor,
        selection: selection,
      ),
    );

    await tester.tap(tileOf('Beta'));
    await tester.pump();
    await tester.tap(tileOf('Gamma'));
    await tester.pump();
    expect(selection.selectedIds, {'b', 'c'});

    final picked = [
      for (final id in selection.selectedIds)
        catalogue.firstWhere((item) => item.id == id),
    ];
    final composed = composeSelectionActions(picked, actionsFor);

    expect(composed, hasLength(1));
    await composed.single.onInvoke();

    expect(ran, ['b', 'c']);
    expect(selection.isEmpty, isTrue);
  });

  testWidgets('swapping presentation keeps the selection', (tester) async {
    final selection = CollectionSelection()..toggleEditing();
    addTearDown(selection.dispose);

    List<ItemAction> noActions(TestItem item) => const [];
    final scrim = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox &&
          widget.color ==
              CarinaColorScheme.light.primary.withValues(alpha: 0.24),
    );

    await pump(
      tester,
      CollectionGrid<TestItem>(
        items: catalogue,
        onOpen: (_) {},
        actions: noActions,
        selection: selection,
      ),
    );
    await tester.tap(tileOf('Alpha'));
    await tester.pump();
    expect(selection.selectedIds, {'a'});

    await pump(
      tester,
      CollectionList<TestItem>(
        items: catalogue,
        onOpen: (_) {},
        actions: noActions,
        selection: selection,
      ),
    );

    expect(selection.selectedIds, {'a'});
    expect(find.byType(CarinaItemRow), findsNWidgets(3));
    expect(scrim, findsOneWidget);
  });
}
