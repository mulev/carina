// Ported from fablum's `premium_settings_section_test.dart`. The donor's two
// hard-coded feature lines become the config's list, and the status row reads
// the injected entitlement instead of a singleton.
import 'package:carina/design_system.dart';
import 'package:carina/monetization.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'paywall_sheet_test_harness.dart';
import 'purchase_service_test_harness.dart';

void main() {
  late PaywallHarness harness;

  setUpAll(CarinaLogger.enableTestMode);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() => harness.dispose());

  Future<void> openSheet(
    WidgetTester tester, {
    bool entitled = false,
    MonetizationConfig config = paywallConfig,
  }) async {
    final entitlement = StoredEntitlement();
    if (entitled) await entitlement.grant();
    harness = PaywallHarness(config: config, entitlement: entitlement);
    await harness.initialize();
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => MonetizationSettingsSheet.show(
                context,
                entitlement: harness.entitlement,
                purchases: harness.service,
                config: config,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  group('MonetizationSettingsSheet', () {
    testWidgets('shows the restore action', (tester) async {
      await openSheet(tester);

      expect(
        find.text(paywallL10n.monetizationRestorePurchasesAction),
        findsOneWidget,
      );
    });

    testWidgets('reports a free user as free', (tester) async {
      await openSheet(tester);

      expect(find.text(paywallL10n.monetizationStatusFree), findsOneWidget);
    });

    testWidgets('reports an entitled user as unlocked', (tester) async {
      await openSheet(tester, entitled: true);

      expect(find.text(paywallL10n.monetizationStatusUnlocked), findsOneWidget);
    });

    testWidgets('shows the features the config supplied', (tester) async {
      await openSheet(tester);

      expect(find.text('Everything included'), findsOneWidget);
      expect(find.text('Whatever comes next'), findsOneWidget);
    });

    testWidgets('offers the purchase to a free user', (tester) async {
      await openSheet(tester);

      expect(
        find.text(paywallL10n.monetizationPaywallPurchaseButton),
        findsOneWidget,
      );
    });

    testWidgets('offers nothing to buy to an entitled user', (tester) async {
      await openSheet(tester, entitled: true);

      expect(
        find.text(paywallL10n.monetizationPaywallPurchaseButton),
        findsNothing,
      );
      expect(
        find.text(paywallL10n.monetizationRestorePurchasesAction),
        findsNothing,
      );
    });

    testWidgets('a forced entitlement decides the status row', (tester) async {
      await openSheet(
        tester,
        config: const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          entitlementOverride: true,
        ),
      );

      expect(find.text(paywallL10n.monetizationStatusUnlocked), findsOneWidget);
    });

    testWidgets('the purchase action opens the paywall', (tester) async {
      await openSheet(tester);

      await tester.tap(
        find.text(paywallL10n.monetizationPaywallPurchaseButton),
      );
      await tester.pumpAndSettle();

      expect(find.text(paywallL10n.monetizationPaywallTitle), findsOneWidget);
    });

    group('restore feedback', () {
      const restored = MonetizationConfig(
        strategy: MonetizationStrategy.lifetimeUnlock,
        productIds: {testProductId},
        restoreOutcome: ForcedRestoreOutcome.restored,
      );
      const notFound = MonetizationConfig(
        strategy: MonetizationStrategy.lifetimeUnlock,
        productIds: {testProductId},
        restoreOutcome: ForcedRestoreOutcome.notFound,
      );
      const pending = MonetizationConfig(
        strategy: MonetizationStrategy.lifetimeUnlock,
        productIds: {testProductId},
        restoreOutcome: ForcedRestoreOutcome.pending,
      );

      Future<void> tapRestore(WidgetTester tester) async {
        final restore = find.text(
          paywallL10n.monetizationRestorePurchasesAction,
        );
        await tester.ensureVisible(restore);
        await tester.tap(restore);
      }

      testWidgets('a successful restore says so', (tester) async {
        await openSheet(tester, config: restored);

        await tapRestore(tester);
        await tester.pumpAndSettle();

        expect(
          find.text(paywallL10n.monetizationRestoreSuccessToast),
          findsOneWidget,
        );
      });

      testWidgets('a restore with nothing to restore says so', (tester) async {
        await openSheet(tester, config: notFound);

        await tapRestore(tester);
        await tester.pumpAndSettle();

        expect(
          find.text(paywallL10n.monetizationRestoreNotFoundToast),
          findsOneWidget,
        );
      });

      testWidgets('the restore action spins while restoring', (tester) async {
        await openSheet(tester, config: pending);

        await tapRestore(tester);
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('the spinner clears once the restore ends', (tester) async {
        await openSheet(tester, config: notFound);

        await tapRestore(tester);
        await tester.pumpAndSettle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
      });
    });

    testWidgets('reserves the bottom system inset in its padding', (
      tester,
    ) async {
      const inset = 48.0;
      harness = PaywallHarness();
      await harness.initialize();
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(bottom: inset),
              viewPadding: const EdgeInsets.only(bottom: inset),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => MonetizationSettingsSheet.show(
                  context,
                  entitlement: harness.entitlement,
                  purchases: harness.service,
                  config: paywallConfig,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      final padding = scrollView.padding!.resolve(TextDirection.ltr);

      expect(padding.bottom, CarinaSpacing.lg + inset);
      expect(padding.top, CarinaSpacing.lg);
    });
  });
}
