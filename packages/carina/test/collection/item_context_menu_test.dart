import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';

void main() {
  group('ItemContextMenu', () {
    CupertinoContextMenuAction actionAt(WidgetTester tester, int index) {
      final menu = tester.widget<CupertinoContextMenu>(
        find.byType(CupertinoContextMenu),
      );
      return menu.actions[index] as CupertinoContextMenuAction;
    }

    Future<void> pumpMenu(
      WidgetTester tester,
      List<ItemAction> actions, {
      Key? anchor,
    }) async {
      final menu = ItemContextMenu(
        actions: actions,
        child: const ColoredBox(
          color: Color(0xFF123456),
          child: Center(child: Text('Cell')),
        ),
      );
      await pumpCarinaApp(
        tester,
        child: SizedBox(
          width: 200,
          height: 300,
          child: anchor == null ? menu : KeyedSubtree(key: anchor, child: menu),
        ),
      );
    }

    testWidgets('a browse-mode cell renders a context-menu shell', (
      tester,
    ) async {
      await pumpMenu(tester, [ItemAction(label: 'Water', onInvoke: () {})]);

      expect(find.byType(CupertinoContextMenu), findsOneWidget);
      expect(find.text('Cell'), findsOneWidget);
    });

    testWidgets('an empty action list leaves the cell without a menu', (
      tester,
    ) async {
      await pumpMenu(tester, const []);

      expect(find.byType(CupertinoContextMenu), findsNothing);
      expect(find.text('Cell'), findsOneWidget);
    });

    testWidgets('the first row closes the menu and runs the app callback', (
      tester,
    ) async {
      var ran = 0;
      await pumpMenu(tester, [
        ItemAction(label: 'Water', onInvoke: () => ran++),
        ItemAction(label: 'Repot', onInvoke: () {}),
      ]);

      actionAt(tester, 0).onPressed!();
      await tester.pumpAndSettle();

      expect(ran, 1);
    });

    testWidgets('the second row runs its own callback, not the first', (
      tester,
    ) async {
      var repotted = 0;
      await pumpMenu(tester, [
        ItemAction(label: 'Water', onInvoke: () {}),
        ItemAction(label: 'Repot', onInvoke: () => repotted++),
      ]);

      actionAt(tester, 1).onPressed!();
      await tester.pumpAndSettle();

      expect(repotted, 1);
    });

    testWidgets('a destructive row closes the menu and runs its callback', (
      tester,
    ) async {
      var deleted = 0;
      await pumpMenu(tester, [
        ItemAction(label: 'Water', onInvoke: () {}),
        ItemAction.delete(onInvoke: () => deleted++),
      ]);

      expect(actionAt(tester, 1).isDestructiveAction, isTrue);

      actionAt(tester, 1).onPressed!();
      await tester.pumpAndSettle();

      expect(deleted, 1);
    });

    testWidgets('a disabled row renders inert rather than hidden', (
      tester,
    ) async {
      await pumpMenu(tester, [
        ItemAction(label: 'Water', onInvoke: () {}, isEnabled: () => false),
        ItemAction(label: 'Repot', onInvoke: () {}),
      ]);

      final menu = tester.widget<CupertinoContextMenu>(
        find.byType(CupertinoContextMenu),
      );
      expect(menu.actions, hasLength(2));
      expect(actionAt(tester, 0).onPressed, isNull);
      expect(actionAt(tester, 1).onPressed, isNotNull);
    });

    testWidgets('a long press on an anchored cell trips no duplicate key', (
      tester,
    ) async {
      // The menu builds its child in three tree locations at once. A GlobalKey
      // inside that subtree throws "Multiple widgets used the same GlobalKey";
      // the anchor sits on a KeyedSubtree around the menu to stay out of it.
      await pumpMenu(tester, [
        ItemAction(label: 'Water', onInvoke: () {}),
        ItemAction.delete(onInvoke: () {}),
      ], anchor: GlobalKey());

      // The menu opens while the finger is still down: the press grows a decoy
      // copy of the cell, and the route arrives once that animation finishes.
      // The decoy phase is exactly when a GlobalKey inside the subtree would
      // exist twice.
      final press = await tester.startGesture(
        tester.getCenter(find.text('Cell')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();
      await press.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CupertinoContextMenuAction), findsNWidgets(2));
    });
  });

  group('ItemContextMenu.sheet', () {
    Future<void> pumpSheet(
      WidgetTester tester,
      List<ItemAction> actions,
    ) async => pumpCarinaApp(
      tester,
      child: Center(
        child: SizedBox(
          width: 250,
          child: ItemContextMenu.sheet(actions: actions),
        ),
      ),
    );

    testWidgets('renders one row per action, in order', (tester) async {
      await pumpSheet(tester, [
        ItemAction.edit(onInvoke: () {}),
        ItemAction(label: 'Repot', onInvoke: () {}),
        ItemAction.delete(onInvoke: () {}),
      ]);

      expect(find.byType(CupertinoContextMenuAction), findsNWidgets(3));
      expect(
        tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(CupertinoContextMenuAction),
                matching: find.byType(Text),
              ),
            )
            .map((text) => text.data),
        ['Edit Details', 'Repot', 'Delete'],
      );
    });

    testWidgets('separates rows with a hairline, none above the first', (
      tester,
    ) async {
      await pumpSheet(tester, [
        ItemAction(label: 'Water', onInvoke: () {}),
        ItemAction(label: 'Repot', onInvoke: () {}),
        ItemAction.delete(onInvoke: () {}),
      ]);

      final hairlines = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.position == DecorationPosition.foreground &&
            widget.decoration ==
                BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: CarinaColorScheme.light.separator,
                      width: 0.4,
                    ),
                  ),
                ),
      );

      expect(hairlines, findsNWidgets(2));
    });

    testWidgets('renders its rows without the gesture that opens a menu', (
      tester,
    ) async {
      await pumpSheet(tester, [ItemAction(label: 'Water', onInvoke: () {})]);

      expect(find.byType(CupertinoContextMenu), findsNothing);
      expect(
        tester
            .widget<CupertinoContextMenuAction>(
              find.byType(CupertinoContextMenuAction),
            )
            .onPressed,
        isNull,
      );
    });
  });
}
