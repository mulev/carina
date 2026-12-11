import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  group('CarinaFilterSection', () {
    Future<void> pumpSection(
      WidgetTester tester, {
      String Function(BuildContext)? currentValueLabel,
      bool initiallyExpanded = false,
      Widget child = const Text('child content'),
    }) async {
      await pumpCarinaApp(
        tester,
        child: CarinaFilterSection(
          label: 'Language',
          currentValueLabel: currentValueLabel,
          initiallyExpanded: initiallyExpanded,
          child: child,
        ),
      );
      await tester.pump();
    }

    testWidgets('renders the section label', (tester) async {
      await pumpSection(tester);

      expect(find.text('Language'), findsOneWidget);
    });

    testWidgets('renders the current value when one is provided', (
      tester,
    ) async {
      await pumpSection(tester, currentValueLabel: (_) => 'English');

      expect(find.text('English'), findsOneWidget);
    });

    testWidgets('hides the child until the section is expanded', (
      tester,
    ) async {
      await pumpSection(tester);

      expect(find.text('child content'), findsNothing);
    });

    testWidgets('tapping the header expands the child', (tester) async {
      await pumpSection(tester);

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();

      expect(find.text('child content'), findsOneWidget);
    });

    testWidgets('tapping the header again collapses the child', (tester) async {
      await pumpSection(tester);

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      expect(find.text('child content'), findsOneWidget);

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      expect(find.text('child content'), findsNothing);
    });

    testWidgets('initiallyExpanded shows the child without a tap', (
      tester,
    ) async {
      await pumpSection(tester, initiallyExpanded: true);

      expect(find.text('child content'), findsOneWidget);
    });

    testWidgets('hides the current value when initially expanded', (
      tester,
    ) async {
      await pumpSection(
        tester,
        currentValueLabel: (_) => 'Dutch',
        initiallyExpanded: true,
      );

      expect(find.text('Dutch'), findsNothing);
    });

    testWidgets('shows the current value when collapsed', (tester) async {
      await pumpSection(tester, currentValueLabel: (_) => 'Dutch');

      expect(find.text('Dutch'), findsOneWidget);
    });

    testWidgets('hides the current value after expanding', (tester) async {
      await pumpSection(tester, currentValueLabel: (_) => 'Dutch');
      expect(find.text('Dutch'), findsOneWidget);

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();

      expect(find.text('Dutch'), findsNothing);
    });

    testWidgets('shows the current value again after collapsing', (
      tester,
    ) async {
      await pumpSection(
        tester,
        currentValueLabel: (_) => 'Dutch',
        initiallyExpanded: true,
      );
      expect(find.text('Dutch'), findsNothing);

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();

      expect(find.text('Dutch'), findsOneWidget);
    });

    testWidgets('re-reads the value getter after a collapse', (tester) async {
      var label = 'Dutch';
      await pumpCarinaApp(
        tester,
        child: StatefulBuilder(
          builder: (context, setState) => CarinaFilterSection(
            label: 'Language',
            currentValueLabel: (_) => label,
            initiallyExpanded: true,
            child: TextButton(
              onPressed: () => setState(() => label = 'Danish'),
              child: const Text('Change language'),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Change language'));
      await tester.pump();

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();

      // The summary must read the current value, not the stale one.
      expect(find.text('Danish'), findsOneWidget);
      expect(find.text('Dutch'), findsNothing);
    });

    testWidgets('keeps the header at the minimum touch target', (tester) async {
      await pumpSection(tester);

      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('Language'),
                    matching: find.byType(InkWell),
                  )
                  .first,
            )
            .height,
        greaterThanOrEqualTo(CarinaSpacing.minTouchTarget),
      );
    });
  });
}
