// The sheet's *lifetime*, not its views: `help_sheet_test.dart` pins what the
// hub and the FAQ render, this file pins how long the controller behind a
// composer row lives. They are separate files because they are separate
// subjects, and because one file holding both would pass 300 lines.
import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'help_test_harness.dart';

Future<void> _openHelp(WidgetTester tester) =>
    openHelpSheet(tester, contentBuilder: helpWithComposer);

void main() {
  testWidgets('dismissing at the minimum detent leaves no disposed controller '
      'behind', (tester) async {
    await _openHelp(tester);

    // Focus is what makes the window reachable. Popping the route moves focus
    // off the field, the Material TextField rebuilds on that focus change,
    // and a rebuild is what re-subscribes to the controller.
    await tester.enterText(find.byKey(composerFieldKey), 'half-written');
    await tester.pumpAndSettle();

    // 800x600 test surface: the sheet opens at 0.85 (510 pt) and its minimum
    // is CarinaBottomSheet.show's 0.4 default (240 pt), because HelpSheet
    // passes no minChildSize. A 300 pt drag undershoots the minimum, the
    // extent clamps there, and `shouldCloseOnMinExtent` pops the route from
    // inside the drag — not from its end, which is the clean path a fling
    // takes.
    await tester.drag(find.byKey(HelpSheet.hubKey), const Offset(0, 300));
    await tester.pump();

    expect(find.byKey(composerFieldKey), findsOneWidget);
    expect(
      tester.getSize(find.byType(CarinaBottomSheet)).height,
      closeTo(240, 1),
      reason: 'the drag must reach the minimum detent, or it pops nothing',
    );

    // The exit transition IS the window: the route's future completed when
    // the reverse started, and the widgets come down only when it finishes.
    // A test that asserts before this line passes with the defect standing.
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Open Help'), findsOneWidget);
  });

  testWidgets('a draft survives the trip to the FAQ and back', (tester) async {
    await _openHelp(tester);

    await tester.enterText(find.byKey(composerFieldKey), 'half-written');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(HelpHubView.faqRowKey));
    await tester.pumpAndSettle();
    expect(find.byKey(HelpSheet.faqKey), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    expect(find.text('half-written'), findsOneWidget);
  });
}
