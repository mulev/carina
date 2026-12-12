import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => CarinaToastController.instance.value = 0);

  double bottomPaddingOf(WidgetTester tester) => tester
      .widget<AnimatedPadding>(find.byType(AnimatedPadding))
      .padding
      .resolve(TextDirection.ltr)
      .bottom;

  group('CarinaToastBody', () {
    testWidgets('renders its child', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: CarinaToastBody(child: Text('content'))),
        ),
      );

      expect(find.text('content'), findsOneWidget);
    });

    testWidgets('pads the bottom when the controller is non-zero', (
      tester,
    ) async {
      CarinaToastController.instance.value = 0;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: CarinaToastBody(child: SizedBox.expand())),
        ),
      );
      expect(bottomPaddingOf(tester), 0);

      CarinaToastController.instance.value = 52;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(bottomPaddingOf(tester), 52);
    });

    testWidgets('resets the padding when the controller resets', (
      tester,
    ) async {
      CarinaToastController.instance.value = 52;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: CarinaToastBody(child: SizedBox.expand())),
        ),
      );
      await tester.pump(const Duration(milliseconds: 220));

      CarinaToastController.instance.value = 0;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(bottomPaddingOf(tester), 0);
    });
  });
}
