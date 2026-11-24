// Ported from fablum's `paywall_sheet_test.dart`. The donor's app-branded
// title and its two hard-coded feature lines become carina's string and the
// config's feature list, so "never advertises audiobooks as premium" becomes
// "shows exactly what the config supplied" — a claim carina can keep for any
// app.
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

  group('CarinaPaywall', () {
    testWidgets('renders the title', (tester) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      expect(find.text(paywallL10n.monetizationPaywallTitle), findsOneWidget);
    });

    testWidgets('shows the benefit caption', (tester) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      expect(
        find.text(paywallL10n.monetizationPaywallSubtitle),
        findsOneWidget,
      );
    });

    testWidgets('shows exactly the features the config supplied', (
      tester,
    ) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      expect(find.text('Everything included'), findsOneWidget);
      expect(find.text('Whatever comes next'), findsOneWidget);
      expect(find.byIcon(Icons.all_inclusive), findsOneWidget);
    });

    testWidgets('shows no feature list when the config supplied none', (
      tester,
    ) async {
      const bare = MonetizationConfig(
        strategy: MonetizationStrategy.lifetimeUnlock,
        productIds: {testProductId},
      );
      harness = PaywallHarness(config: bare);
      await harness.initialize();
      await openPaywallSheet(tester, harness, config: bare);

      expect(find.text('Everything included'), findsNothing);
      expect(find.byIcon(Icons.all_inclusive), findsNothing);
    });

    testWidgets('shows the price when a product is loaded', (tester) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      expect(find.textContaining(r'$9.99'), findsOneWidget);
    });

    testWidgets('labels the button Subscribe for a subscription', (
      tester,
    ) async {
      const subscription = MonetizationConfig(
        strategy: MonetizationStrategy.subscription,
        productIds: {testSubscriptionId},
      );
      harness = PaywallHarness(config: subscription);
      await harness.initialize();
      await openPaywallSheet(tester, harness, config: subscription);

      expect(
        find.textContaining(paywallL10n.monetizationPaywallSubscribeButton),
        findsOneWidget,
      );
    });

    testWidgets('hides the purchase button when the store is unavailable', (
      tester,
    ) async {
      harness = PaywallHarness(storeAvailable: false);
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      // The title contains the same verb, so the button is identified by the
      // price it carries.
      expect(find.textContaining(r'$9.99'), findsNothing);
    });

    testWidgets('shows the unavailable notice when the store is down', (
      tester,
    ) async {
      harness = PaywallHarness(storeAvailable: false);
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      expect(
        find.text(paywallL10n.monetizationPaywallStoreUnavailable),
        findsOneWidget,
      );
    });

    testWidgets('shows the retry button when the store is down', (
      tester,
    ) async {
      harness = PaywallHarness(storeAvailable: false);
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      expect(
        find.text(paywallL10n.monetizationPaywallStoreRetry),
        findsOneWidget,
      );
    });

    testWidgets('keeps the restore button even with no store', (tester) async {
      harness = PaywallHarness(storeAvailable: false);
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      expect(
        find.text(paywallL10n.monetizationPaywallRestoreButton),
        findsOneWidget,
      );
    });

    testWidgets('the purchase button buys', (tester) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      await tester.tap(find.textContaining(r'$9.99'));
      await tester.pump();

      expect(harness.store.buyCount, 1);
    });

    testWidgets('the restore button restores', (tester) async {
      harness = PaywallHarness();
      // Emit restored as the restore runs, so the completer resolves and no
      // timer is left pending.
      harness.store.onRestore = harness.store.emitRestored;
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
      await tester.pumpAndSettle();

      expect(harness.store.restoreCount, 1);
    });

    testWidgets('the purchase button shows a spinner while purchasing', (
      tester,
    ) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      await tester.tap(find.textContaining(r'$9.99'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('a successful purchase dismisses the sheet', (tester) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      harness.store.emitPurchased();
      await tester.pumpAndSettle();

      expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);
    });

    testWidgets('a restored purchase dismisses the sheet', (tester) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      harness.store.emitRestored();
      await tester.pumpAndSettle();

      expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);
    });

    testWidgets('a purchase that resolves to restored says welcome back', (
      tester,
    ) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      await tester.tap(find.textContaining(r'$9.99'));
      await tester.pump();
      harness.store.emitRestored();
      await tester.pumpAndSettle();

      expect(
        find.text(paywallL10n.monetizationPaywallRestoredOnPurchaseToast),
        findsOneWidget,
      );
      expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);
    });

    testWidgets('an error shows the error line', (tester) async {
      harness = PaywallHarness();
      await harness.initialize();
      await openPaywallSheet(tester, harness);

      harness.store.emitError();
      await tester.pumpAndSettle();

      expect(find.text(paywallL10n.monetizationPaywallError), findsOneWidget);
    });
  });

  group('CarinaPaywall edge-to-edge', () {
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
                onPressed: () => CarinaPaywall.show(
                  context,
                  purchases: harness.service,
                  config: (_) => paywallConfig,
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
