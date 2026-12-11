import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: CarinaTheme.light(),
    locale: const Locale('en'),
    home: Scaffold(body: child),
  );

  group('CarinaSearchField', () {
    testWidgets('forwards text changes to onChanged', (tester) async {
      var latestValue = '';

      await tester.pumpWidget(
        wrap(CarinaSearchField(onChanged: (value) => latestValue = value)),
      );

      await tester.enterText(find.byType(TextField), 'Library');

      expect(latestValue, 'Library');
    });

    testWidgets('forwards submissions to onSubmitted', (tester) async {
      String? submittedValue;

      await tester.pumpWidget(
        wrap(
          CarinaSearchField(
            onChanged: (_) {},
            onSubmitted: (value) => submittedValue = value,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Search term');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      expect(submittedValue, 'Search term');
    });

    testWidgets('shows animated cancel control when focused and clears text', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Prefilled');
      var cancelCalls = 0;

      await tester.pumpWidget(
        wrap(
          CarinaSearchField(
            controller: controller,
            onChanged: (_) {},
            onCancel: () => cancelCalls++,
          ),
        ),
      );

      expect(controller.text, 'Prefilled');

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(controller.text, isEmpty);
      expect(cancelCalls, 1);
    });

    testWidgets('compact constructor omits the cancel button entirely', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(CarinaSearchField.compact(onChanged: (_) {})),
      );

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsNothing);
    });

    testWidgets('honors autofocus and custom hint text', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaSearchField(
            onChanged: (_) {},
            autofocus: true,
            hint: 'Find a book',
          ),
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.autofocus, isTrue);
      expect(find.text('Find a book'), findsOneWidget);
    });

    testWidgets('cancelLabel replaces the platform word, drawn and announced', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          CarinaSearchField(
            onChanged: (_) {},
            autofocus: true,
            cancelLabel: 'Abbrechen',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsNothing);
      expect(find.text('Abbrechen'), findsOneWidget);
      expect(
        tester
            .widgetList<Semantics>(find.byType(Semantics))
            .any((node) => node.properties.label == 'Abbrechen'),
        isTrue,
      );
    });
  });
}
