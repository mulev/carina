import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: CarinaTheme.light(),
  home: Scaffold(body: child),
);

void main() {
  group('CarinaTextField', () {
    testWidgets('forwards hint text and text callbacks', (tester) async {
      String? changedValue;
      String? submittedValue;

      await tester.pumpWidget(
        _wrap(
          CarinaTextField(
            hintText: 'Search books',
            textInputAction: TextInputAction.done,
            onChanged: (value) => changedValue = value,
            onSubmitted: (value) => submittedValue = value,
          ),
        ),
      );

      expect(find.text('Search books'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Dune');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(changedValue, 'Dune');
      expect(submittedValue, 'Dune');
    });

    testWidgets('renders error text with destructive styling', (tester) async {
      await tester.pumpWidget(
        _wrap(const CarinaTextField(errorText: 'Title is required')),
      );

      final errorText = tester.widget<Text>(find.text('Title is required'));

      expect(errorText.style?.color, CarinaColorScheme.light.destructive);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.height == CarinaSpacing.xs,
        ),
        findsOneWidget,
      );
    });
  });
}
