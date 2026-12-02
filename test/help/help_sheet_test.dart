// Ports fablum's `test/features/help/help_sheet_test.dart:19-22` and
// `:101-118` — the title, the swap to the FAQ view and the way back. The
// Android case has no donor test: fablum reads `Platform.isAndroid`, which a
// widget test cannot drive, so the behaviour shipped untested upstream.
import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'help_test_harness.dart';

void main() {
  final longFaq = HelpContent(
    sections: const [
      HelpSection(rows: [HelpFaqRow()]),
    ],
    faq: [
      for (var i = 0; i < 25; i++)
        HelpFaqEntry(
          question: 'Question $i?',
          answer: 'Answer $i.',
          category: 'Group ${i % 3}',
        ),
    ],
  );

  group('HelpSheet', () {
    testWidgets('opens on the hub, titled Help', (tester) async {
      await openHelpSheet(tester);

      expect(find.text('Help'), findsOneWidget);
      expect(find.byKey(HelpSheet.hubKey), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
    });

    testWidgets('asks for its content again when refreshOn notifies', (
      tester,
    ) async {
      final quota = ValueNotifier<int>(5);
      addTearDown(quota.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => HelpSheet.show(
                  context,
                  refreshOn: quota,
                  contentBuilder: (_, _) => HelpContent(
                    sections: [
                      HelpSection(
                        rows: [
                          HelpActionRow(
                            icon: Icons.inbox,
                            label: 'Room for ${quota.value}',
                            onTap: () {},
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                child: const Text('Open Help'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Help'));
      await tester.pumpAndSettle();
      expect(find.text('Room for 5'), findsOneWidget);

      // The sheet is open while the number moves — the case a snapshot taken
      // when it opened could not answer.
      quota.value = 3;
      await tester.pumpAndSettle();

      expect(find.text('Room for 3'), findsOneWidget);
    });

    testWidgets('opens over a content value an app hands in ready-built', (
      tester,
    ) async {
      // The shape an app with nothing moving behind the sheet uses, and the
      // one carina shipped before `refreshOn` existed. A builder is what an
      // app needs when an answer quotes something that moves; an app without
      // one must not have to wrap its content in a closure to keep compiling.
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => HelpSheet.show(
                  context,
                  content: HelpContent(
                    sections: [
                      HelpSection(
                        rows: [
                          HelpActionRow(
                            icon: Icons.inbox,
                            label: 'Built once',
                            onTap: () {},
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                child: const Text('Open Help'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Help'));
      await tester.pumpAndSettle();

      expect(find.text('Built once'), findsOneWidget);
    });

    testWidgets('tapping the FAQ row swaps to the FAQ view', (tester) async {
      await navigateToFaq(tester);

      expect(find.byKey(HelpSheet.faqKey), findsOneWidget);
      expect(find.byKey(HelpSheet.hubKey), findsNothing);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    });

    testWidgets('the FAQ view is titled FAQ', (tester) async {
      await navigateToFaq(tester);

      // Once in the title, once as the hub row behind it is gone.
      expect(find.text('FAQ'), findsOneWidget);
    });

    testWidgets('the back affordance is labelled for a screen reader', (
      tester,
    ) async {
      await navigateToFaq(tester);

      expect(
        find.bySemanticsLabel('Back'),
        findsOneWidget,
        reason: 'the icon alone leaves the control unnamed',
      );
    });

    testWidgets('the back affordance returns to the hub', (tester) async {
      await navigateToFaq(tester);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      expect(find.byKey(HelpSheet.hubKey), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
    });

    testWidgets('a view change resets the shared scroll offset', (
      tester,
    ) async {
      await navigateToFaq(tester, content: longFaq);
      final controller =
          tester.widget<ListView>(find.byType(ListView)).controller!
            ..jumpTo(120);
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(0));

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      expect(controller.offset, 0);
    });

    group('on Android', () {
      // The variant sets and unsets the override around the test body;
      // a tearDown would run after the framework's own check and fail it.
      final android = TargetPlatformVariant.only(TargetPlatform.android);

      testWidgets('system back returns to the hub instead of dismissing', (
        tester,
      ) async {
        await navigateToFaq(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.byKey(HelpSheet.hubKey), findsOneWidget);
        expect(find.text('Help'), findsOneWidget);
      }, variant: android);

      testWidgets('system back on the hub dismisses the sheet', (tester) async {
        await openHelpSheet(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.byKey(HelpSheet.hubKey), findsNothing);
        expect(find.text('Open Help'), findsOneWidget);
      }, variant: android);
    });
  });

  // Stands in for fablum's `integration_test/help_sheet_test.dart:87-138`
  // ("full flow: open -> FAQ -> back -> licenses -> back -> dismiss"). Carina
  // is a library package with no runner to boot, so the flow runs here and the
  // device-level port waits for Phase 31's reference app.
  group('full flow', () {
    testWidgets('open, FAQ, search, expand, back, act, dismiss', (
      tester,
    ) async {
      var followed = 0;
      var acted = 0;
      await openHelpSheet(
        tester,
        content: sampleHelpContent(
          onAction: () => acted++,
          onFollowLink: () => followed++,
        ),
      );
      expect(find.text('Help'), findsOneWidget);

      await tester.tap(find.byKey(HelpHubView.faqRowKey));
      await tester.pumpAndSettle();
      expect(find.byKey(HelpSheet.faqKey), findsOneWidget);

      await tester.enterText(find.byKey(HelpFaqView.searchFieldKey), 'offline');
      await tester.pumpAndSettle();
      expect(find.text('How do I add an item?'), findsNothing);

      await tester.tap(find.text('Does it work offline?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(sampleLinkLabel));
      await tester.pumpAndSettle();
      expect(followed, 1);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      expect(find.byKey(HelpSheet.hubKey), findsOneWidget);

      await tester.tap(find.text(sampleActionLabel));
      await tester.pumpAndSettle();
      expect(acted, 1);

      await tester.drag(find.byKey(HelpSheet.hubKey), const Offset(0, 800));
      await tester.pumpAndSettle();

      expect(find.byKey(HelpSheet.hubKey), findsNothing);
      expect(find.text('Open Help'), findsOneWidget);
    });

    testWidgets('open, rest, rest lower, dismiss, re-open on an empty field', (
      tester,
    ) async {
      // The walk's phone surface, so the heights below are the ones HLP-17
      // reports: 0.85 of 852 opens at 724.2 and the 0.4 default floors it at
      // 340.8.
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await openHelpSheet(tester, contentBuilder: helpWithComposer);

      double height() => tester.getSize(find.byType(CarinaBottomSheet)).height;
      Future<void> dragDown(double by) async {
        await tester.drag(find.byKey(HelpSheet.hubKey), Offset(0, by));
        await tester.pumpAndSettle();
      }

      expect(height(), closeTo(724.2, 0.5));
      await tester.enterText(find.byKey(composerFieldKey), 'half-written');
      await tester.pumpAndSettle();

      await dragDown(150);
      final firstRest = height();
      expect(firstRest, lessThan(724.2 - 1));

      await dragDown(150);
      expect(height(), lessThan(firstRest - 1));

      // Below the 340.8 minimum, so the extent clamps there and the route
      // pops.
      await dragDown(420);
      expect(find.byKey(HelpSheet.hubKey), findsNothing);

      await tester.tap(find.text('Open Help'));
      await tester.pumpAndSettle();
      expect(find.byKey(composerFieldKey), findsOneWidget);
      expect(find.text('half-written'), findsNothing);
    });
  });
}
