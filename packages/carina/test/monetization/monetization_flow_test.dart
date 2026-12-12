// The facet end to end: a config, an assembly, a fake store, and a gate an
// app wrapped around an action. Nothing here names a product, a price or a
// limit — the rule under test is the app's, supplied as a closure, which is
// the whole point of the phase.
import 'package:carina/carina.dart';
import 'package:carina/design_system.dart';
import 'package:carina/monetization.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'paywall_sheet_test_harness.dart';
import 'purchase_service_test_harness.dart';

void main() {
  late FakePurchaseStore store;

  setUpAll(CarinaLogger.enableTestMode);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = FakePurchaseStore()..products = [purchaseProduct()];
  });

  tearDown(() => store.dispose());

  /// An app rule that admits nothing until the purchase lands — the shape
  /// fablum's count rule and komiro's format rule both take once exhausted.
  StoredEntitlement exhaustedRule() =>
      StoredEntitlement(rule: (entitlement, _, _) => entitlement.isEntitled);

  Monetization assemble({
    MonetizationStrategy strategy = MonetizationStrategy.lifetimeUnlock,
    ForcedPurchaseOutcome purchaseOutcome = ForcedPurchaseOutcome.real,
    ForcedRestoreOutcome restoreOutcome = ForcedRestoreOutcome.real,
    CarinaEntitlement? entitlement,
  }) => Monetization.fromConfig(
    MonetizationConfig(
      strategy: strategy,
      productIds: const {testProductId},
      purchaseOutcome: purchaseOutcome,
      restoreOutcome: restoreOutcome,
    ),
    entitlement: entitlement,
    store: store,
  );

  /// Pumps an app whose single button runs [onTap] with its own context.
  Future<void> pumpGate(
    WidgetTester tester,
    Future<void> Function(BuildContext context) onTap,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => onTap(context),
              child: const Text('add'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('add'));
    await tester.pumpAndSettle();
  }

  testWidgets('a denied action opens the paywall and runs once unlocked', (
    tester,
  ) async {
    final monetization = assemble(
      purchaseOutcome: ForcedPurchaseOutcome.success,
      entitlement: exhaustedRule(),
    );
    await monetization.initialize();
    var added = 0;
    var granted = false;

    await pumpGate(tester, (context) async {
      granted = await CarinaPaywall.guard(
        context,
        entitlement: monetization.entitlement,
        purchases: monetization.purchases,
        config: MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: const {testProductId},
          purchaseOutcome: ForcedPurchaseOutcome.success,
        ),
        action: () async => added += 1,
      );
    });

    expect(find.text(paywallL10n.monetizationPaywallTitle), findsOneWidget);
    expect(added, 0);

    await tester.tap(find.textContaining(r'$9.99'));
    await tester.pumpAndSettle();

    expect(granted, isTrue);
    expect(added, 1);
    expect(monetization.entitlement.isEntitled, isTrue);
    monetization.dispose();
  });

  testWidgets('a declined paywall runs nothing and persists nothing', (
    tester,
  ) async {
    final monetization = assemble(entitlement: exhaustedRule());
    await monetization.initialize();
    var added = 0;
    var granted = true;

    await pumpGate(tester, (context) async {
      granted = await CarinaPaywall.guard(
        context,
        entitlement: monetization.entitlement,
        purchases: monetization.purchases,
        action: () async => added += 1,
      );
    });
    // Dismiss the sheet the way a user does: tap the barrier above it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(granted, isFalse);
    expect(added, 0);
    expect(monetization.entitlement.isEntitled, isFalse);
    // `load()` wrote the first-run flag; a declined paywall never flips it.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('carina_entitled'), isFalse);
    monetization.dispose();
  });

  testWidgets('a restore on a fresh install unlocks and dismisses', (
    tester,
  ) async {
    final monetization = assemble(
      restoreOutcome: ForcedRestoreOutcome.restored,
      entitlement: exhaustedRule(),
    );
    await monetization.initialize();

    await pumpGate(tester, (context) async {
      await CarinaPaywall.guard(
        context,
        entitlement: monetization.entitlement,
        purchases: monetization.purchases,
        config: const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.restored,
        ),
        action: () async {},
      );
    });
    await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
    await tester.pumpAndSettle();

    expect(monetization.entitlement.isEntitled, isTrue);
    expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);
    expect(
      find.text(paywallL10n.monetizationRestoreSuccessToast),
      findsOneWidget,
    );
    monetization.dispose();
  });

  testWidgets('nothing to restore leaves the user free and says so', (
    tester,
  ) async {
    final monetization = assemble(entitlement: exhaustedRule());
    await monetization.initialize();

    await pumpGate(tester, (context) async {
      await CarinaPaywall.guard(
        context,
        entitlement: monetization.entitlement,
        purchases: monetization.purchases,
        config: const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.notFound,
        ),
        action: () async {},
      );
    });
    await tester.tap(find.text(paywallL10n.monetizationPaywallRestoreButton));
    await tester.pumpAndSettle();

    expect(monetization.entitlement.isEntitled, isFalse);
    expect(
      find.text(paywallL10n.monetizationRestoreNotFoundToast),
      findsOneWidget,
    );
    expect(find.text(paywallL10n.monetizationPaywallTitle), findsOneWidget);
    monetization.dispose();
  });

  testWidgets('a paid-upfront app never queries the store or paywalls', (
    tester,
  ) async {
    final monetization = assemble(strategy: MonetizationStrategy.paidUpfront);
    await monetization.initialize();
    var added = 0;

    await pumpGate(tester, (context) async {
      await CarinaPaywall.guard(
        context,
        entitlement: monetization.entitlement,
        purchases: monetization.purchases,
        action: () async => added += 1,
      );
    });

    expect(monetization.purchases, isNull);
    expect(store.queriedProductIds, isEmpty);
    expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);
    expect(added, 1);
  });

  testWidgets("an app's own paywall replaces carina's and still unlocks", (
    tester,
  ) async {
    final monetization = assemble(
      purchaseOutcome: ForcedPurchaseOutcome.success,
      entitlement: exhaustedRule(),
    );
    await monetization.initialize();
    var added = 0;

    final slots = CarinaSlots(
      home: (_) => const SizedBox.shrink(),
      paywall: (context) => Material(
        child: ElevatedButton(
          onPressed: () async {
            await monetization.purchases?.purchase();
            if (context.mounted) Navigator.of(context).pop(true);
          },
          child: const Text("the app's own offer"),
        ),
      ),
    );

    await pumpGate(tester, (context) async {
      await CarinaPaywall.guard(
        context,
        entitlement: monetization.entitlement,
        purchases: monetization.purchases,
        config: const MonetizationConfig(
          strategy: MonetizationStrategy.lifetimeUnlock,
          productIds: {testProductId},
          purchaseOutcome: ForcedPurchaseOutcome.success,
        ),
        slots: slots,
        action: () async => added += 1,
      );
    });

    expect(find.text("the app's own offer"), findsOneWidget);
    expect(find.text(paywallL10n.monetizationPaywallTitle), findsNothing);

    await tester.tap(find.text("the app's own offer"));
    await tester.pumpAndSettle();

    expect(monetization.entitlement.isEntitled, isTrue);
    expect(added, 1);
    monetization.dispose();
  });
}
