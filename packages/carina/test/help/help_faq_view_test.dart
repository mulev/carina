// Ports fablum's `test/features/help/help_faq_test.dart:13-119`: the search
// field, the category headers, expand and collapse, and the three search
// cases. The donor's fixture was its own 27 localized questions; here it is
// the sample content the app would pass. The link case is new — it is the one
// thing carina's model adds to the donor's entry.
import 'package:carina/help.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'help_test_harness.dart';

void main() {
  Widget faqView({VoidCallback? onFollowLink}) =>
      HelpFaqView(entries: sampleHelpContent(onFollowLink: onFollowLink).faq);

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byKey(HelpFaqView.searchFieldKey), query);
    await tester.pumpAndSettle();
  }

  group('HelpFaqView', () {
    testWidgets('shows the search field', (tester) async {
      await pumpHelpView(tester, faqView());

      expect(find.byKey(HelpFaqView.searchFieldKey), findsOneWidget);
    });

    testWidgets('shows a header per category, upper-cased', (tester) async {
      await pumpHelpView(tester, faqView());

      for (final category in sampleCategories) {
        expect(find.text(category.toUpperCase()), findsOneWidget);
      }
    });

    testWidgets('an entry expands on tap', (tester) async {
      await pumpHelpView(tester, faqView());

      await tester.tap(find.text('How do I add an item?'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Tap the + button'), findsOneWidget);
    });

    testWidgets('a short answer is centred, as ExpansionTile centres it', (
      tester,
    ) async {
      await pumpHelpView(tester, faqView());

      await tester.tap(find.text('How do I add an item?'));
      await tester.pumpAndSettle();

      // Visible wherever an answer fits one line — a wide window or a short
      // translation. Wrapping it in a left alignment would pin it to the edge
      // in exactly that case and change nothing in any other.
      final answer = find.textContaining('Tap the + button');
      final list = find.byType(ListView).first;
      expect(
        tester.getCenter(answer).dx,
        moreOrLessEquals(tester.getCenter(list).dx, epsilon: 1),
      );
    });

    testWidgets('an entry collapses on a second tap', (tester) async {
      await pumpHelpView(tester, faqView());
      final question = find.text('How do I add an item?');

      await tester.tap(question);
      await tester.pumpAndSettle();
      await tester.tap(question);
      await tester.pumpAndSettle();

      expect(find.textContaining('Tap the + button'), findsNothing);
    });

    testWidgets('search filters questions', (tester) async {
      await pumpHelpView(tester, faqView());

      await search(tester, 'turn a page');

      expect(find.text('How do I turn a page?'), findsOneWidget);
      expect(find.text('How do I add an item?'), findsNothing);
    });

    testWidgets('search also filters by answer text', (tester) async {
      await pumpHelpView(tester, faqView());

      await search(tester, 'top-right corner');

      expect(find.text('How do I add an item?'), findsOneWidget);
      expect(find.text('How do I turn a page?'), findsNothing);
    });

    testWidgets('search with no results shows the empty state', (tester) async {
      await pumpHelpView(tester, faqView());

      await search(tester, 'xyznonexistent');

      expect(find.text('No matching questions found.'), findsOneWidget);
    });

    testWidgets('a query that empties one category drops its header', (
      tester,
    ) async {
      await pumpHelpView(tester, faqView());

      await search(tester, 'page');

      expect(find.text('READER'), findsOneWidget);
      expect(find.text('LIBRARY'), findsNothing);
    });

    testWidgets('an entry with no category renders without a header', (
      tester,
    ) async {
      await pumpHelpView(tester, faqView());

      await search(tester, 'offline');

      expect(find.text('Does it work offline?'), findsOneWidget);
      for (final category in sampleCategories) {
        expect(find.text(category.toUpperCase()), findsNothing);
      }
    });

    testWidgets('a link renders under the answer and runs its callback', (
      tester,
    ) async {
      var followed = 0;
      await pumpHelpView(tester, faqView(onFollowLink: () => followed++));

      await search(tester, 'offline');
      await tester.tap(find.text('Does it work offline?'));
      await tester.pumpAndSettle();

      expect(find.text(sampleLinkLabel), findsOneWidget);

      await tester.tap(find.text(sampleLinkLabel));
      await tester.pumpAndSettle();

      expect(followed, 1);
    });

    testWidgets('an entry with no link shows none', (tester) async {
      await pumpHelpView(tester, faqView());

      await tester.tap(find.text('How do I add an item?'));
      await tester.pumpAndSettle();

      expect(find.text(sampleLinkLabel), findsNothing);
    });

    testWidgets('no entries at all shows the empty state', (tester) async {
      await pumpHelpView(tester, const HelpFaqView(entries: []));

      expect(find.text('No matching questions found.'), findsOneWidget);
    });
  });
}
