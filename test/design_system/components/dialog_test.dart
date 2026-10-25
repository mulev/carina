import 'dart:async';

import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  group('CarinaDialog', () {
    testWidgets('show pushes a route rendering the title and the content', (
      tester,
    ) async {
      final key = await pumpCarinaApp(tester);

      unawaited(
        CarinaDialog.show<void>(
          context: key.currentContext!,
          title: 'Remove item',
          content: const Text('This cannot be undone.'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CarinaDialog), findsOneWidget);
      expect(find.text('Remove item'), findsOneWidget);
      expect(find.text('This cannot be undone.'), findsOneWidget);
    });

    testWidgets('the horizontal layout lays its actions side by side', (
      tester,
    ) async {
      final key = await pumpCarinaApp(tester);

      unawaited(
        CarinaDialog.show<void>(
          context: key.currentContext!,
          title: 'Remove item',
          content: const Text('body'),
          actions: const [Text('Cancel'), Text('Remove')],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getCenter(find.text('Cancel')).dy,
        tester.getCenter(find.text('Remove')).dy,
      );
      expect(
        tester.getCenter(find.text('Cancel')).dx,
        lessThan(tester.getCenter(find.text('Remove')).dx),
      );
    });

    testWidgets('the stacked layout lays its actions one above the other', (
      tester,
    ) async {
      final key = await pumpCarinaApp(tester);

      unawaited(
        CarinaDialog.show<void>(
          context: key.currentContext!,
          title: 'Remove item',
          content: const Text('body'),
          actions: const [Text('Cancel'), Text('Remove')],
          actionsLayout: CarinaDialogActionsLayout.stacked,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getCenter(find.text('Cancel')).dy,
        lessThan(tester.getCenter(find.text('Remove')).dy),
      );
      expect(
        tester.getCenter(find.text('Cancel')).dx,
        tester.getCenter(find.text('Remove')).dx,
      );
    });

    testWidgets('an empty actions list renders no action area', (tester) async {
      final key = await pumpCarinaApp(tester);

      unawaited(
        CarinaDialog.show<void>(
          context: key.currentContext!,
          title: 'Remove item',
          content: const Text('body'),
        ),
      );
      await tester.pumpAndSettle();

      // The only xl-high gap in the dialog is the one above the action row.
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.height == CarinaSpacing.xl,
        ),
        findsNothing,
      );
    });

    testWidgets('barrierDismissible: false survives a barrier tap', (
      tester,
    ) async {
      final key = await pumpCarinaApp(tester);

      unawaited(
        CarinaDialog.show<void>(
          context: key.currentContext!,
          title: 'Remove item',
          content: const Text('body'),
          barrierDismissible: false,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byType(CarinaDialog), findsOneWidget);
    });

    testWidgets('the default barrier dismisses the dialog on a tap', (
      tester,
    ) async {
      final key = await pumpCarinaApp(tester);

      unawaited(
        CarinaDialog.show<void>(
          context: key.currentContext!,
          title: 'Remove item',
          content: const Text('body'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byType(CarinaDialog), findsNothing);
    });

    testWidgets('show completes with the value an action pops', (tester) async {
      final key = await pumpCarinaApp(tester);

      final result = CarinaDialog.show<String>(
        context: key.currentContext!,
        title: 'Remove item',
        content: const Text('body'),
        actions: [
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).pop('removed'),
              child: const Text('Remove'),
            ),
          ),
        ],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(await result, 'removed');
    });
  });
}
