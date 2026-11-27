// Ported from fablum's `paywall_sheet_debug_override_test.dart`, all 10 cases.
// The donor drove them through a mutable debug singleton; here each case
// builds the `MonetizationConfig` it is about, which is the same surface a
// release build never sets and the debug overlay writes.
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

  Future<void> open(
    WidgetTester tester,
    MonetizationConfig config, {
    bool storeAvailable = true,
  }) async {
    harness = PaywallHarness(config: config, storeAvailable: storeAvailable);
    await harness.initialize();
    await openPaywallSheet(tester, harness, config: config);
  }

  group('CarinaPaywall config overrides', () {
    testWidgets('a forced-unavailable store drives the unavailable branch', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          storeAvailableOverride: false,
        ),
      );

      expect(
        find.text(paywallL10n.monetizationPaywallStoreUnavailable),
        findsOneWidget,
      );
    });

    testWidgets('a forced price appears on the purchase button', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          storeAvailableOverride: true,
          productPriceOverride: r'$19.99',
        ),
      );

      expect(find.textContaining(r'$19.99'), findsOneWidget);
    });

    testWidgets('a declared price never replaces the one the store answered', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          storeAvailableOverride: true,
          productPriceFallback: r'$1.00',
        ),
      );

      expect(find.textContaining(r'$9.99'), findsOneWidget);
      expect(find.textContaining(r'$1.00'), findsNothing);
    });

    testWidgets('a declared price prices the button for an empty store', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          productPriceFallback: r'$1.00',
        ),
        storeAvailable: false,
      );

      expect(find.textContaining(r'$1.00'), findsOneWidget);
      expect(
        find.text(paywallL10n.monetizationPaywallStoreUnavailable),
        findsNothing,
      );
    });

    testWidgets('a forced purchase success unlocks and dismisses', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          purchaseOutcome: ForcedPurchaseOutcome.success,
        ),
      );

      await tester.tap(find.textContaining(r'$9.99'));
      await tester.pumpAndSettle();

      expect(harness.entitlement.isEntitled, isTrue);
      expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);
    });

    testWidgets('a forced purchase error shows the error line', (tester) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          purchaseOutcome: ForcedPurchaseOutcome.error,
        ),
      );

      await tester.tap(find.textContaining(r'$9.99'));
      await tester.pumpAndSettle();

      expect(find.text(paywallL10n.monetizationPaywallError), findsOneWidget);
    });

    testWidgets('a forced restore success unlocks', (tester) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.restored,
        ),
      );

      await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
      await tester.pumpAndSettle();

      expect(harness.entitlement.isEntitled, isTrue);
    });

    testWidgets('a forced not-found restore unlocks nothing', (tester) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.notFound,
        ),
      );

      await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
      await tester.pumpAndSettle();

      expect(harness.entitlement.isEntitled, isFalse);
    });

    testWidgets('a pending restore shows the spinner', (tester) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.pending,
        ),
      );

      await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('a not-found restore says no purchase was found', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.notFound,
        ),
      );

      await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
      await tester.pumpAndSettle();

      expect(
        find.text(paywallL10n.monetizationRestoreNotFoundToast),
        findsOneWidget,
      );
    });

    testWidgets('a restore that succeeds says the purchase was restored', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.restored,
        ),
      );

      await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
      await tester.pumpAndSettle();

      expect(
        find.text(paywallL10n.monetizationRestoreSuccessToast),
        findsOneWidget,
      );
      expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);
    });

    testWidgets('an explicit restore skips the welcome-back line', (
      tester,
    ) async {
      await open(
        tester,
        const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.restored,
        ),
      );

      await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
      await tester.pumpAndSettle();

      expect(
        find.text(paywallL10n.monetizationRestoreSuccessToast),
        findsOneWidget,
      );
      expect(
        find.text(paywallL10n.monetizationPaywallRestoredOnPurchaseToast),
        findsNothing,
      );
    });

    testWidgets('the config resolver runs on the sheet route, not the caller', (
      tester,
    ) async {
      harness = PaywallHarness();
      await harness.initialize();
      late ModalRoute<Object?> callerRoute;
      ModalRoute<Object?>? resolvedOn;

      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                callerRoute = ModalRoute.of(context)!;
                return ElevatedButton(
                  onPressed: () => CarinaPaywall.show(
                    context,
                    purchases: harness.service,
                    config: (sheetContext) {
                      resolvedOn = ModalRoute.of(sheetContext);
                      return paywallConfig;
                    },
                  ),
                  child: const Text('open'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(resolvedOn, isNotNull);
      expect(resolvedOn, isNot(callerRoute));
      expect(find.text('Everything included'), findsOneWidget);
    });

    testWidgets('an app that declares no config gets the default sheet', (
      tester,
    ) async {
      harness = PaywallHarness(
        config: const MonetizationConfig(
          strategy: MonetizationStrategy.subscription,
          productIds: {testProductId},
          paywallFeatures: [
            PaywallFeature(icon: Icons.star, label: 'A line the app declared'),
          ],
        ),
      );
      await harness.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    CarinaPaywall.show(context, purchases: harness.service),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text(paywallL10n.monetizationPaywallTitle), findsOneWidget);
      expect(find.text('A line the app declared'), findsNothing);
      expect(
        find.text('${paywallL10n.monetizationPaywallPurchaseButton} — \$9.99'),
        findsOneWidget,
      );
      expect(
        find.textContaining(paywallL10n.monetizationPaywallSubscribeButton),
        findsNothing,
      );
    });
  });
}
