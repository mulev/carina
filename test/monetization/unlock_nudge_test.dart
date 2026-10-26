// Ported from fablum's `post_reading_nudge_test.dart`. The donor's singleton
// unlock service becomes an injected entitlement, and `debugNudgeEligible`
// becomes `MonetizationConfig.entitlementOverride`: one rule — what the config
// forces, else what the entitlement reports — now decides every surface.
import 'package:carina/design_system.dart';
import 'package:carina/monetization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'paywall_sheet_test_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpNudge(
    WidgetTester tester, {
    required CarinaEntitlement entitlement,
    required Future<bool> Function(BuildContext) showPaywall,
    MonetizationConfig config = const MonetizationConfig(),
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => UnlockNudge.show(
                context,
                entitlement: entitlement,
                config: config,
                showPaywall: showPaywall,
              ),
              child: const Text('trigger'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('trigger'));
    await tester.pumpAndSettle();
  }

  group('UnlockNudge', () {
    testWidgets('offers the unlock to a free user', (tester) async {
      await pumpNudge(
        tester,
        entitlement: StoredEntitlement(),
        showPaywall: (_) async => false,
      );

      expect(
        find.text(paywallL10n.monetizationUnlockNudgeTitle),
        findsOneWidget,
      );
      expect(
        find.text(paywallL10n.monetizationUnlockNudgeBody),
        findsOneWidget,
      );
    });

    testWidgets('says nothing to an entitled user', (tester) async {
      final entitlement = StoredEntitlement();
      await entitlement.grant();

      await pumpNudge(
        tester,
        entitlement: entitlement,
        showPaywall: (_) async => false,
      );

      expect(find.text(paywallL10n.monetizationUnlockNudgeTitle), findsNothing);
    });

    testWidgets('the call to action opens the paywall', (tester) async {
      var opened = false;

      await pumpNudge(
        tester,
        entitlement: StoredEntitlement(),
        showPaywall: (_) async {
          opened = true;
          return false;
        },
      );
      await tester.tap(find.text(paywallL10n.monetizationUnlockNudgeCta));
      await tester.pumpAndSettle();

      expect(opened, isTrue);
    });

    testWidgets('dismissing opens nothing', (tester) async {
      var opened = false;

      await pumpNudge(
        tester,
        entitlement: StoredEntitlement(),
        showPaywall: (_) async {
          opened = true;
          return false;
        },
      );
      await tester.tap(find.text(paywallL10n.monetizationUnlockNudgeDismiss));
      await tester.pumpAndSettle();

      expect(find.text(paywallL10n.monetizationUnlockNudgeTitle), findsNothing);
      expect(opened, isFalse);
    });

    testWidgets('a forced-free config nudges an entitled user', (tester) async {
      final entitlement = StoredEntitlement();
      await entitlement.grant();

      await pumpNudge(
        tester,
        entitlement: entitlement,
        config: const MonetizationConfig(entitlementOverride: false),
        showPaywall: (_) async => false,
      );

      expect(
        find.text(paywallL10n.monetizationUnlockNudgeTitle),
        findsOneWidget,
      );
    });

    testWidgets('clearing the override restores the suppression', (
      tester,
    ) async {
      final entitlement = StoredEntitlement();
      await entitlement.grant();

      await pumpNudge(
        tester,
        entitlement: entitlement,
        showPaywall: (_) async => false,
      );

      expect(find.text(paywallL10n.monetizationUnlockNudgeTitle), findsNothing);
    });
  });
}
