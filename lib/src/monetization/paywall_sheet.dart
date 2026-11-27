import 'dart:async';

import 'package:flutter/material.dart';

import '../bootstrap/carina_slots.dart';
import '../design_system/components/bottom_sheet.dart';
import '../design_system/components/button.dart';
import '../design_system/components/toast.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'entitlement.dart';
import 'monetization_config.dart';
import 'monetization_strategy.dart';
import 'purchase_service.dart';
import 'purchase_state.dart';

/// The config a surface falls back to when an app declares none.
MonetizationConfig _defaultConfig(BuildContext context) =>
    const MonetizationConfig();

/// The purchase surface, and the gate an app wraps around a paid action.
abstract final class CarinaPaywall {
  /// Opens the paywall and reports whether it ended in an unlock.
  ///
  /// [config] is resolved inside the sheet's own builder, not here: an app
  /// whose feature lines are localized reads them off the route that shows
  /// them, rather than off a caller's context the surface is about to leave.
  ///
  /// [slots] is tier 4 of the override model: when the app registered a
  /// paywall builder, that widget is shown instead of carina's sheet, and
  /// whatever it pops is the answer.
  static Future<bool> show(
    BuildContext context, {
    required CarinaPurchaseService purchases,
    MonetizationConfig Function(BuildContext context) config = _defaultConfig,
    CarinaSlots? slots,
  }) async {
    final appPaywall = slots?.paywall;
    if (appPaywall != null) {
      final replaced = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: appPaywall,
      );
      return replaced ?? false;
    }
    final unlocked = await CarinaBottomSheet.show<bool>(
      context: context,
      initialChildSize: 0.55,
      minChildSize: 0.45,
      builder: (scrollController) => _PaywallSheetContent(
        purchases: purchases,
        config: config,
        scrollController: scrollController,
      ),
    );
    return unlocked ?? false;
  }

  /// Runs [action] when the app's rule allows it.
  ///
  /// Otherwise opens the paywall and retries once, which is the shape both
  /// donors hand-rolled around their import paths. Reports whether [action]
  /// ran. [subject] and [quantity] are passed to the rule untouched.
  ///
  /// [purchases] is null for a strategy that sells nothing — a paid-upfront
  /// or free app — and then the rule's answer is final: there is no paywall to
  /// open, so one call site serves every strategy.
  static Future<bool> guard(
    BuildContext context, {
    required CarinaEntitlement entitlement,
    required Future<void> Function() action,
    CarinaPurchaseService? purchases,
    MonetizationConfig config = const MonetizationConfig(),
    CarinaSlots? slots,
    Object? subject,
    int quantity = 1,
  }) async {
    bool allowed() =>
        config.entitlementOverride ??
        entitlement.allows(subject: subject, quantity: quantity);

    if (allowed()) {
      await action();
      return true;
    }
    if (purchases == null) return false;
    final unlocked = await show(
      context,
      purchases: purchases,
      config: (_) => config,
      slots: slots,
    );
    if (!unlocked || !allowed()) return false;
    await action();
    return true;
  }
}

/// The sheet body: caption, the app's feature lines, buy, restore.
class _PaywallSheetContent extends StatefulWidget {
  const _PaywallSheetContent({
    required this.purchases,
    required this.config,
    required this.scrollController,
  });

  final CarinaPurchaseService purchases;
  final MonetizationConfig Function(BuildContext context) config;
  final ScrollController scrollController;

  @override
  State<_PaywallSheetContent> createState() => _PaywallSheetContentState();
}

class _PaywallSheetContentState extends State<_PaywallSheetContent> {
  late final StreamSubscription<PurchaseState> _purchaseSub;
  late PurchaseState _state = widget.purchases.state;

  @override
  void initState() {
    super.initState();
    _purchaseSub = widget.purchases.stateStream.listen(_onState);
  }

  @override
  void dispose() {
    _purchaseSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config(context);
    final l10n = context.carinaL10n;
    final colors = context.carinaColors;
    final product = widget.purchases.productDetails;
    final isPurchasing = _state == PurchaseState.purchasing;

    return CarinaBottomSheet(
      title: l10n.monetizationPaywallTitle,
      content: SingleChildScrollView(
        controller: widget.scrollController,
        padding: EdgeInsets.fromLTRB(
          CarinaSpacing.lg,
          CarinaSpacing.lg,
          CarinaSpacing.lg,
          CarinaSpacing.lg + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.monetizationPaywallSubtitle,
              style: CarinaTypography.caption1.copyWith(
                color: colors.secondaryLabel,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: CarinaSpacing.lg),
            for (final feature in config.paywallFeatures)
              _FeatureRow(feature: feature),
            const SizedBox(height: CarinaSpacing.xl),
            // `productDetails` answers what to show; `isAvailable` answers
            // whether it can be sold. A declared fallback resolves over a
            // store that answered nothing, so a priced button needs both.
            if (product != null && widget.purchases.isAvailable) ...[
              CarinaButton.primary(
                label: _buyLabel(product.price, config.strategy),
                onPressed: isPurchasing ? null : widget.purchases.purchase,
                isLoading: isPurchasing,
              ),
              const SizedBox(height: CarinaSpacing.sm),
            ] else ...[
              Text(
                l10n.monetizationPaywallStoreUnavailable,
                style: CarinaTypography.footnote.copyWith(
                  color: colors.secondaryLabel,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: CarinaSpacing.sm),
              CarinaButton.secondary(
                label: l10n.monetizationPaywallStoreRetry,
                onPressed: _retry,
              ),
              const SizedBox(height: CarinaSpacing.sm),
            ],
            CarinaButton.text(
              label: l10n.monetizationPaywallRestoreButton,
              onPressed: _restore,
              isLoading: _state == PurchaseState.restoring,
            ),
            if (_state == PurchaseState.error)
              Padding(
                padding: const EdgeInsets.only(top: CarinaSpacing.sm),
                child: Text(
                  l10n.monetizationPaywallError,
                  style: CarinaTypography.caption1.copyWith(
                    color: colors.destructive,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The price is part of the label when the store supplied one. A forced
  /// store with nothing loaded has no price, and carina invents none.
  String _buyLabel(String price, MonetizationStrategy strategy) {
    final l10n = context.carinaL10n;
    final verb = strategy == MonetizationStrategy.subscription
        ? l10n.monetizationPaywallSubscribeButton
        : l10n.monetizationPaywallPurchaseButton;
    return price.isEmpty ? verb : '$verb — $price';
  }

  void _onState(PurchaseState state) {
    if (!mounted) return;
    final previous = _state;
    setState(() => _state = state);
    // A purchase the store answered with "you already own this" is a restore
    // the user did not ask for: say so, rather than letting the sheet vanish.
    if (state == PurchaseState.restored &&
        previous == PurchaseState.purchasing) {
      CarinaToast.show(
        context,
        message: context.carinaL10n.monetizationPaywallRestoredOnPurchaseToast,
      );
    }
    if (state == PurchaseState.purchased || state == PurchaseState.restored) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _restore() async {
    final l10n = context.carinaL10n;
    // Captured before the await: a successful restore pops this sheet, and the
    // toast still has to land somewhere.
    final overlay = Overlay.of(context);
    final restored = await widget.purchases.restorePurchases();
    CarinaToast.showIn(
      overlay,
      message: restored
          ? l10n.monetizationRestoreSuccessToast
          : l10n.monetizationRestoreNotFoundToast,
    );
  }

  Future<void> _retry() async {
    await widget.purchases.initialize();
    if (mounted) setState(() {});
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.feature});

  final PaywallFeature feature;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: CarinaSpacing.xs),
    child: Row(
      children: [
        Icon(feature.icon, size: 20, color: context.carinaColors.primary),
        const SizedBox(width: CarinaSpacing.sm),
        Expanded(child: Text(feature.label, style: CarinaTypography.body)),
      ],
    ),
  );
}
