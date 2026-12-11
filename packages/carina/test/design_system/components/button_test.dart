import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: CarinaTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('CarinaButton', () {
    testWidgets(
      'default constructor renders a primary FilledButton and calls onPressed',
      (tester) async {
        var pressed = false;

        await tester.pumpWidget(
          _wrap(CarinaButton(label: 'Save', onPressed: () => pressed = true)),
        );

        expect(find.byType(FilledButton), findsOneWidget);

        await tester.tap(find.text('Save'));
        await tester.pump();

        expect(pressed, isTrue);
      },
    );

    testWidgets('loading state shows a spinner instead of the label', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const CarinaButton(label: 'Save', onPressed: null, isLoading: true),
        ),
      );

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );

      expect(find.text('Save'), findsNothing);
      expect(indicator.strokeWidth, 2);
      expect(indicator.valueColor, isA<AlwaysStoppedAnimation<Color?>>());
      expect(indicator.valueColor!.value, Colors.white);
    });
  });
}
