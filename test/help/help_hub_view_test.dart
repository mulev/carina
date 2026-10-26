// Ports fablum's `test/features/help/help_sheet_test.dart:83-99` (the FAQ row)
// and `:173-213` (the bottom inset). The donor's feedback-field and legal-row
// cases become assertions about a custom row and an action row, because those
// were its content expressed as code and are now the app's to pass in.
import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'help_test_harness.dart';

void main() {
  HelpHubView hub(HelpContent content, {VoidCallback? onOpenFaq}) =>
      HelpHubView(content: content, onOpenFaq: onOpenFaq ?? () {});

  group('HelpHubView', () {
    testWidgets('renders a section title upper-cased', (tester) async {
      await pumpHelpView(tester, hub(sampleHelpContent()));

      expect(find.text('FEEDBACK'), findsOneWidget);
      expect(find.text('LEGAL'), findsOneWidget);
    });

    testWidgets('a section with no title renders no header', (tester) async {
      await pumpHelpView(
        tester,
        hub(
          const HelpContent(
            sections: [
              HelpSection(rows: [HelpCustomRow(child: Text('body'))]),
            ],
          ),
        ),
      );

      expect(find.text('body'), findsOneWidget);
      expect(find.byType(Divider), findsNothing);
    });

    testWidgets('rows render in the order the app listed them', (tester) async {
      await pumpHelpView(tester, hub(sampleHelpContent()));

      final composer = tester.getTopLeft(find.text('Feedback composer')).dy;
      final faq = tester.getTopLeft(find.byKey(HelpHubView.faqRowKey)).dy;
      final legal = tester.getTopLeft(find.text(sampleActionLabel)).dy;

      expect(composer, lessThan(faq));
      expect(faq, lessThan(legal));
    });

    testWidgets('a custom row renders the app widget verbatim', (tester) async {
      await pumpHelpView(tester, hub(sampleHelpContent()));

      expect(find.text('Feedback composer'), findsOneWidget);
    });

    testWidgets('an action row runs its callback on tap', (tester) async {
      var taps = 0;
      await pumpHelpView(
        tester,
        hub(sampleHelpContent(onAction: () => taps++)),
      );

      await tester.tap(find.text(sampleActionLabel));
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('the FAQ row opens the FAQ view', (tester) async {
      var opened = 0;
      await pumpHelpView(
        tester,
        hub(sampleHelpContent(), onOpenFaq: () => opened++),
      );

      expect(find.text('FAQ'), findsOneWidget);
      await tester.tap(find.byKey(HelpHubView.faqRowKey));
      await tester.pumpAndSettle();

      expect(opened, 1);
    });

    testWidgets('a FAQ row with no entries behind it renders nothing', (
      tester,
    ) async {
      await pumpHelpView(
        tester,
        hub(
          const HelpContent(
            sections: [
              HelpSection(rows: [HelpFaqRow()]),
            ],
          ),
        ),
      );

      expect(find.byKey(HelpHubView.faqRowKey), findsNothing);
      expect(find.text('FAQ'), findsNothing);
    });

    testWidgets('a FAQ row takes the app label when it has one', (
      tester,
    ) async {
      await pumpHelpView(
        tester,
        hub(
          const HelpContent(
            sections: [
              HelpSection(rows: [HelpFaqRow(label: 'Questions')]),
            ],
            faq: [HelpFaqEntry(question: 'Q', answer: 'A')],
          ),
        ),
      );

      expect(find.text('Questions'), findsOneWidget);
      expect(find.text('FAQ'), findsNothing);
    });

    testWidgets('sections are separated by a divider', (tester) async {
      await pumpHelpView(tester, hub(sampleHelpContent()));

      expect(find.byType(Divider), findsNWidgets(2));
    });

    testWidgets('reserves the bottom system inset in its scroll padding', (
      tester,
    ) async {
      const inset = 48.0;
      await pumpHelpView(
        tester,
        hub(sampleHelpContent()),
        viewPadding: const EdgeInsets.only(bottom: inset),
      );

      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      final padding = scrollView.padding!.resolve(TextDirection.ltr);

      expect(padding.bottom, CarinaSpacing.sm + inset);
      expect(padding.top, CarinaSpacing.sm);
    });
  });
}
