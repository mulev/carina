import 'dart:async';

import 'package:carina/debug.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<void> trigger;

  setUp(() {
    trigger = StreamController<void>.broadcast(sync: true);
  });

  tearDown(() {
    trigger.close();
  });

  Widget buildOverlay({
    List<CarinaDebugAction> actions = const [],
    Widget child = const Text('child content'),
    List<Stream<void>>? triggers,
  }) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(
      body: CarinaDebugOverlay(
        actions: actions,
        triggers: triggers ?? [trigger.stream],
        child: child,
      ),
    ),
  );

  Positioned badgePosition(WidgetTester tester) => tester.widget<Positioned>(
    find.ancestor(of: find.text('DEV'), matching: find.byType(Positioned)),
  );

  Future<void> pressCtrlBackslash(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.backslash);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.backslash);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
  }

  testWidgets('renders child widget', (tester) async {
    await tester.pumpWidget(buildOverlay(child: const Text('hello world')));
    expect(find.text('hello world'), findsOneWidget);
  });

  testWidgets('DEV badge is visible by default', (tester) async {
    await tester.pumpWidget(buildOverlay());
    expect(find.text('DEV'), findsOneWidget);
  });

  testWidgets('dragging badge updates its position', (tester) async {
    await tester.pumpWidget(buildOverlay());
    final initialRight = badgePosition(tester).right;

    await tester.drag(find.text('DEV'), const Offset(-50, 0));
    await tester.pump();

    expect(badgePosition(tester).right, isNot(initialRight));
  });

  testWidgets('badge clamps to screen bounds on drag', (tester) async {
    await tester.pumpWidget(buildOverlay());

    await tester.drag(find.text('DEV'), const Offset(5000, 0));
    await tester.pump();

    // Right is clamped to [8, screen width - 64] = [8, 736] in test.
    expect(badgePosition(tester).right, greaterThanOrEqualTo(8.0));
    expect(badgePosition(tester).right, lessThanOrEqualTo(736.0));
  });

  testWidgets('tapping badge opens dev tools panel', (tester) async {
    await tester.pumpWidget(buildOverlay());

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();

    expect(find.text('Dev Tools'), findsOneWidget);
  });

  testWidgets('registered actions appear in panel', (tester) async {
    await tester.pumpWidget(
      buildOverlay(
        actions: [
          CarinaDebugAction(
            label: 'Action One',
            panelBuilder: (_) => const Text('panel 1'),
          ),
          CarinaDebugAction(
            label: 'Action Two',
            panelBuilder: (_) => const Text('panel 2'),
          ),
        ],
      ),
    );

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();

    expect(find.text('Action One'), findsOneWidget);
    expect(find.text('Action Two'), findsOneWidget);
  });

  testWidgets('tapping an action opens its panelBuilder', (tester) async {
    await tester.pumpWidget(
      buildOverlay(
        actions: [
          CarinaDebugAction(
            label: 'My Action',
            panelBuilder: (_) => const Text('action panel content'),
          ),
        ],
      ),
    );

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Action'));
    await tester.pumpAndSettle();

    expect(find.text('action panel content'), findsOneWidget);
  });

  testWidgets('"Hide overlay" item always appears in panel', (tester) async {
    await tester.pumpWidget(buildOverlay());

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();

    expect(find.text('Hide overlay'), findsOneWidget);
  });

  testWidgets('tapping "Hide overlay" closes sheet and hides badge', (
    tester,
  ) async {
    await tester.pumpWidget(buildOverlay());

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hide overlay'));
    await tester.pumpAndSettle();

    expect(find.text('Dev Tools'), findsNothing);
    expect(find.text('DEV'), findsNothing);
  });

  testWidgets('long-pressing badge hides it', (tester) async {
    await tester.pumpWidget(buildOverlay());

    await tester.longPress(find.text('DEV'));
    await tester.pump();

    expect(find.text('DEV'), findsNothing);
  });

  testWidgets(r'keyboard shortcut Ctrl+\ toggles visibility', (tester) async {
    await tester.pumpWidget(buildOverlay());
    expect(find.text('DEV'), findsOneWidget);

    await pressCtrlBackslash(tester);
    expect(find.text('DEV'), findsNothing);

    await pressCtrlBackslash(tester);
    expect(find.text('DEV'), findsOneWidget);
  });

  testWidgets('badge restores to last dragged position after a trigger', (
    tester,
  ) async {
    await tester.pumpWidget(buildOverlay());

    await tester.drag(find.text('DEV'), const Offset(-50, -30));
    await tester.pump();

    final dragged = badgePosition(tester);

    await tester.longPress(find.text('DEV'));
    await tester.pump();

    trigger.add(null);
    await tester.pump();

    final restored = badgePosition(tester);
    expect(restored.right, dragged.right);
    expect(restored.bottom, dragged.bottom);
  });

  testWidgets('a trigger event toggles visibility', (tester) async {
    await tester.pumpWidget(buildOverlay());
    expect(find.text('DEV'), findsOneWidget);

    trigger.add(null);
    await tester.pump();

    expect(find.text('DEV'), findsNothing);
  });

  testWidgets('triggers are debounced — rapid events count as one', (
    tester,
  ) async {
    await tester.pumpWidget(buildOverlay());

    trigger
      ..add(null)
      ..add(null);
    await tester.pump();

    expect(find.text('DEV'), findsNothing);
  });

  testWidgets('a trigger error does not toggle visibility', (tester) async {
    await tester.pumpWidget(buildOverlay());

    trigger.addError(Exception('boom'));
    await tester.pump();

    expect(find.text('DEV'), findsOneWidget);
  });

  testWidgets('a second trigger stream toggles the same badge', (tester) async {
    final second = StreamController<void>.broadcast(sync: true);
    addTearDown(second.close);

    await tester.pumpWidget(
      buildOverlay(triggers: [trigger.stream, second.stream]),
    );
    expect(find.text('DEV'), findsOneWidget);

    second.add(null);
    await tester.pump();

    expect(find.text('DEV'), findsNothing);
  });

  testWidgets('the debounce window is shared across trigger streams', (
    tester,
  ) async {
    final second = StreamController<void>.broadcast(sync: true);
    addTearDown(second.close);

    await tester.pumpWidget(
      buildOverlay(triggers: [trigger.stream, second.stream]),
    );

    // One event per stream, back to back: one toggle, not two.
    trigger.add(null);
    await tester.pump();
    second.add(null);
    await tester.pump();

    expect(find.text('DEV'), findsNothing);
  });
}
