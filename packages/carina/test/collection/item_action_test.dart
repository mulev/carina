import 'dart:async';

import 'package:carina/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';

void main() {
  group('ItemAction', () {
    test('an app-declared row defaults its id to its label', () {
      final action = ItemAction(label: 'Water', onInvoke: () {});

      expect(action.id, 'Water');
      expect(action.isDestructive, isFalse);
      expect(action.isEnabled(), isTrue);
      expect(action.icon, isNull);
    });

    test('an app-declared row keeps the id it was given', () {
      final action = ItemAction(
        label: 'Water',
        id: 'app.water',
        onInvoke: () {},
      );

      expect(action.id, 'app.water');
    });

    testWidgets('an app-declared row renders its label verbatim', (
      tester,
    ) async {
      final key = await pumpCarinaApp(tester);
      final action = ItemAction(label: 'Water', onInvoke: () {});

      expect(action.label(key.currentContext!), 'Water');
    });

    testWidgets('delete reads its label from MaterialLocalizations', (
      tester,
    ) async {
      final key = await pumpCarinaApp(tester);
      final action = ItemAction.delete(onInvoke: () {});

      // No carina delegate is registered here: Flutter already ships the word
      // in all 51 locales, so the row costs carina no key.
      expect(action.label(key.currentContext!), 'Delete');
      expect(action.id, ItemAction.deleteId);
      expect(action.isDestructive, isTrue);
      expect(action.icon, CupertinoIcons.delete);
    });

    testWidgets('edit reads its label from carina strings', (tester) async {
      final key = await pumpCarinaApp(tester);
      final action = ItemAction.edit(onInvoke: () {});

      expect(action.label(key.currentContext!), 'Edit Details');
      expect(action.id, ItemAction.editId);
      expect(action.isDestructive, isFalse);
      expect(action.icon, CupertinoIcons.pencil);
    });

    test('a false predicate leaves the row present but disabled', () {
      final action = ItemAction(
        label: 'Water',
        onInvoke: () {},
        isEnabled: () => false,
      );

      expect(action.isEnabled(), isFalse);
    });

    test(
      'onInvoke runs once per invocation and its future is awaited',
      () async {
        var calls = 0;
        final completer = Completer<void>();
        final action = ItemAction(
          label: 'Water',
          onInvoke: () async {
            calls++;
            await completer.future;
          },
        );

        final pending = Future<void>.value(action.onInvoke());
        expect(calls, 1);

        completer.complete();
        await pending;
        expect(calls, 1);
      },
    );
  });

  group('composeSelectionActions', () {
    ItemActionsBuilder<String> rowsOf(Map<String, List<ItemAction>> byItem) =>
        (item) => byItem[item] ?? const [];

    test('an empty selection composes nothing', () {
      expect(
        composeSelectionActions<String>(const [], (_) => const []),
        isEmpty,
      );
    });

    test('a row only some selected items offer is dropped', () {
      final composed = composeSelectionActions(
        const ['a', 'b'],
        rowsOf({
          'a': [
            ItemAction(label: 'Shared', onInvoke: () {}),
            ItemAction(label: 'Only A', onInvoke: () {}),
          ],
          'b': [ItemAction(label: 'Shared', onInvoke: () {})],
        }),
      );

      expect(composed.map((row) => row.id), ['Shared']);
    });

    test('a row disabled for one selected item is dropped', () {
      final composed = composeSelectionActions(
        const ['a', 'b'],
        rowsOf({
          'a': [ItemAction(label: 'Shared', onInvoke: () {})],
          'b': [
            ItemAction(
              label: 'Shared',
              onInvoke: () {},
              isEnabled: () => false,
            ),
          ],
        }),
      );

      expect(composed, isEmpty);
    });

    test('a composed row fans out to every item, in selection order', () async {
      final ran = <String>[];
      final composed = composeSelectionActions(
        const ['b', 'a'],
        rowsOf({
          'a': [ItemAction(label: 'Shared', onInvoke: () => ran.add('a'))],
          'b': [ItemAction(label: 'Shared', onInvoke: () => ran.add('b'))],
        }),
      );

      await composed.single.onInvoke();

      expect(ran, ['b', 'a']);
    });

    test('a composed row waits for each callback before the next', () async {
      final gate = Completer<void>();
      final ran = <String>[];
      final composed = composeSelectionActions(
        const ['a', 'b'],
        rowsOf({
          'a': [
            ItemAction(
              label: 'Shared',
              onInvoke: () async {
                await gate.future;
                ran.add('a');
              },
            ),
          ],
          'b': [ItemAction(label: 'Shared', onInvoke: () => ran.add('b'))],
        }),
      );

      final pending = Future<void>.value(composed.single.onInvoke());
      expect(ran, isEmpty);

      gate.complete();
      await pending;
      expect(ran, ['a', 'b']);
    });

    test('composition keeps the first item order and the destructive flag', () {
      final composed = composeSelectionActions(
        const ['a', 'b'],
        rowsOf({
          'a': [
            ItemAction.edit(onInvoke: () {}),
            ItemAction.delete(onInvoke: () {}),
          ],
          'b': [
            ItemAction.delete(onInvoke: () {}),
            ItemAction.edit(onInvoke: () {}),
          ],
        }),
      );

      expect(composed.map((row) => row.id), [
        ItemAction.editId,
        ItemAction.deleteId,
      ]);
      expect(composed.map((row) => row.isDestructive), [false, true]);
    });

    test('a composed row is enabled even when its sources ask every build', () {
      final composed = composeSelectionActions(
        const ['a'],
        rowsOf({
          'a': [
            ItemAction(label: 'Shared', onInvoke: () {}, isEnabled: () => true),
          ],
        }),
      );

      expect(composed.single.isEnabled(), isTrue);
    });
  });
}
