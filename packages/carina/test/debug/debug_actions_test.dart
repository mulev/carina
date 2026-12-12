import 'dart:async';

import 'package:carina/debug.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builtIn holds the two carina actions, in order', () {
    expect(CarinaDebugActions.builtIn.map((action) => action.label).toList(), [
      'Fire toasts',
      'Locale override',
    ]);
  });

  testWidgets('every built-in panelBuilder builds its panel', (tester) async {
    for (final action in CarinaDebugActions.builtIn) {
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          // The production host: the sheet builds every panel inside its own
          // ListView, which lays it out with unbounded height.
          home: Scaffold(
            body: ListView(children: [Builder(builder: action.panelBuilder)]),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: action.label);
    }
  });

  testWidgets('app actions appended to builtIn appear after them', (
    tester,
  ) async {
    final trigger = StreamController<void>.broadcast(sync: true);
    addTearDown(trigger.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: CarinaDebugOverlay(
            actions: [
              ...CarinaDebugActions.builtIn,
              CarinaDebugAction(
                label: 'App action',
                panelBuilder: (_) => const Text('app panel'),
              ),
            ],
            triggers: [trigger.stream],
            child: const Text('child content'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();

    final labels = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => (tile.title! as Text).data)
        .toList();
    expect(labels, [
      'Fire toasts',
      'Locale override',
      'App action',
      'Hide overlay',
    ]);
  });
}
