// Ported from fablum's `paywall_sheet_test_harness.dart`. `AppTheme.light`
// becomes `CarinaTheme.light()`, the strings come from `CarinaLocalizationsEn`
// rather than the app's lookup, and the donor's three loose globals become one
// object a case holds — the store it emits into, the entitlement it asserts
// on, and the service the sheet is driven by.
import 'package:carina/carina.dart';
import 'package:carina/design_system.dart';
import 'package:carina/l10n/carina_localizations_en.dart';
import 'package:carina/monetization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'purchase_service_test_harness.dart';

/// Carina's English strings, for an assertion that names one.
final paywallL10n = CarinaLocalizationsEn();

/// The default config a surface suite opens with: one lifetime product and the
/// two feature lines an app would have supplied.
const paywallConfig = MonetizationConfig(
  strategy: MonetizationStrategy.lifetimeUnlock,
  productIds: {testProductId},
  paywallFeatures: [
    PaywallFeature(icon: Icons.all_inclusive, label: 'Everything included'),
    PaywallFeature(icon: Icons.auto_awesome, label: 'Whatever comes next'),
  ],
);

/// One surface case's objects: the store it emits into, the entitlement it
/// asserts on, and the service the surface is driven by.
class PaywallHarness {
  PaywallHarness._(this.store, this.entitlement, this.service);

  /// Builds a service over a fresh store, with [config] applied.
  factory PaywallHarness({
    bool storeAvailable = true,
    MonetizationConfig config = paywallConfig,
    CarinaEntitlement? entitlement,
  }) {
    final store = FakePurchaseStore()
      ..available = storeAvailable
      ..products = storeAvailable
          ? [
              for (final id in config.resolvedProductIds)
                purchaseProduct(id: id),
            ]
          : [];
    final resolved = entitlement ?? StoredEntitlement();
    return PaywallHarness._(
      store,
      resolved,
      CarinaPurchaseService(
        store: store,
        entitlement: resolved,
        config: config,
      ),
    );
  }

  /// The store the surface's service talks to.
  final FakePurchaseStore store;

  /// What the surface reads entitlement from.
  final CarinaEntitlement entitlement;

  /// The service the surface drives.
  final CarinaPurchaseService service;

  /// Loads the configured products, as an app does at boot.
  Future<void> initialize() => service.initialize();

  /// Closes the service and the store. Every case calls it in its tear-down.
  Future<void> dispose() async {
    service.dispose();
    await store.dispose();
  }
}

/// Pumps a themed app with one button that opens the paywall, then taps it.
Future<void> openPaywallSheet(
  WidgetTester tester,
  PaywallHarness harness, {
  MonetizationConfig config = paywallConfig,
  CarinaSlots? slots,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => CarinaPaywall.show(
              context,
              purchases: harness.service,
              config: (_) => config,
              slots: slots,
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
