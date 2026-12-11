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

  /// Pumps a host that offers the nudge and runs [afterShow] once the nudge
  /// reports itself finished — which is where a real caller pops its own route.
  Future<void> pumpNudge(
    WidgetTester tester, {
    required CarinaEntitlement entitlement,
    required Future<bool> Function(BuildContext) showPaywall,
    MonetizationConfig config = const MonetizationConfig(),
    void Function(BuildContext context)? afterShow,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                await UnlockNudge.show(
                  context,
                  entitlement: entitlement,
                  config: config,
                  showPaywall: showPaywall,
                );
                if (context.mounted) afterShow?.call(context);
              },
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

    testWidgets('the caller resumes only once the paywall has closed', (
      tester,
    ) async {
      await pumpNudge(
        tester,
        entitlement: StoredEntitlement(),
        showPaywall: (context) async {
          await showModalBottomSheet<void>(
            context: context,
            builder: (_) => const Text('paywall'),
          );
          return false;
        },
        // What every real caller does next: pop my own route the moment the
        // nudge reports itself finished.
        afterShow: (context) => Navigator.of(context).pop(),
      );
      await tester.tap(find.text(paywallL10n.monetizationUnlockNudgeCta));
      await tester.pumpAndSettle();

      expect(find.text('paywall'), findsOneWidget);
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
