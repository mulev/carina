// Ports the three structural cases from fablum's
// `test/features/help/help_sheet_test.dart:215-254` ("Show tips again"), which
// were the only donor cases about the row itself rather than about what one
// particular row did.
import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'help_test_harness.dart';

void main() {
  group('HelpNavigationRow', () {
    testWidgets('renders its icon and label', (tester) async {
      await pumpHelpView(
        tester,
        HelpNavigationRow(
          icon: Icons.privacy_tip_outlined,
          label: 'Privacy Policy',
          onTap: () {},
        ),
      );

      expect(find.byIcon(Icons.privacy_tip_outlined), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
    });

    testWidgets('a tap runs the callback', (tester) async {
      var taps = 0;
      await pumpHelpView(
        tester,
        HelpNavigationRow(
          icon: Icons.help_outline,
          label: 'FAQ',
          onTap: () => taps++,
        ),
      );

      await tester.tap(find.text('FAQ'));
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('navigating rows carry a chevron', (tester) async {
      await pumpHelpView(
        tester,
        HelpNavigationRow(icon: Icons.help_outline, label: 'FAQ', onTap: () {}),
      );

      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets('the row carries no chevron — it acts, it does not navigate', (
      tester,
    ) async {
      await pumpHelpView(
        tester,
        HelpNavigationRow(
          icon: Icons.refresh,
          label: 'Show tips again',
          onTap: () {},
          showChevron: false,
        ),
      );

      expect(find.byIcon(Icons.chevron_right), findsNothing);
    });

    testWidgets('the row is a full touch target high', (tester) async {
      await pumpHelpView(
        tester,
        HelpNavigationRow(icon: Icons.help_outline, label: 'FAQ', onTap: () {}),
      );

      final height = tester.getSize(find.byType(HelpNavigationRow)).height;
      expect(height, greaterThanOrEqualTo(CarinaSpacing.minTouchTarget));
    });
  });
}
