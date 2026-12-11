import 'package:carina/debug.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPanel(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light(),
      home: const Scaffold(body: CarinaFireToastsPanel()),
    ),
  );

  Future<void> tapCount(WidgetTester tester, IconData icon, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byIcon(icon));
      await tester.pump();
    }
  }

  testWidgets('default count is 2', (tester) async {
    await pumpPanel(tester);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('increment increases the count', (tester) async {
    await pumpPanel(tester);
    await tapCount(tester, Icons.add, 1);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('decrement decreases the count', (tester) async {
    await pumpPanel(tester);
    await tapCount(tester, Icons.remove, 1);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('decrement stops at 1', (tester) async {
    await pumpPanel(tester);
    await tapCount(tester, Icons.remove, 3);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('increment stops at 5', (tester) async {
    await pumpPanel(tester);
    await tapCount(tester, Icons.add, 5);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('the fire button reads singular at 1', (tester) async {
    await pumpPanel(tester);
    await tapCount(tester, Icons.remove, 1);
    expect(find.text('Fire 1 toast'), findsOneWidget);
  });

  testWidgets('the fire button reads plural at 3', (tester) async {
    await pumpPanel(tester);
    await tapCount(tester, Icons.add, 1);
    expect(find.text('Fire 3 toasts'), findsOneWidget);
  });

  testWidgets('the fire button fires that many toasts', (tester) async {
    await pumpPanel(tester);
    await tapCount(tester, Icons.add, 1);

    await tester.tap(find.text('Fire 3 toasts'));
    await tester.pump();

    expect(find.text('Debug toast 1 of 3'), findsOneWidget);
    expect(find.text('Debug toast 2 of 3'), findsOneWidget);
    expect(find.text('Debug toast 3 of 3'), findsOneWidget);
  });
}
