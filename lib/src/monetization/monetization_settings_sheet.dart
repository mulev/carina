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
import 'paywall_sheet.dart';
import 'purchase_service.dart';
import 'purchase_state.dart';

/// The monetization section of an app's settings: what the user has, and the
/// two ways to get it.
abstract final class MonetizationSettingsSheet {
  /// Opens the section over [context].
  static Future<void> show(
    BuildContext context, {
    required CarinaEntitlement entitlement,
    required CarinaPurchaseService purchases,
    MonetizationConfig config = const MonetizationConfig(),
    CarinaSlots? slots,
  }) => CarinaBottomSheet.show<void>(
    context: context,
    initialChildSize: 0.5,
    minChildSize: 0.35,
    maxChildSize: 0.7,
    builder: (scrollController) => _SettingsContent(
      entitlement: entitlement,
      purchases: purchases,
      config: config,
      slots: slots,
      callerContext: context,
      scrollController: scrollController,
    ),
  );
}

class _SettingsContent extends StatefulWidget {
  const _SettingsContent({
    required this.entitlement,
    required this.purchases,
    required this.config,
    required this.slots,
    required this.callerContext,
    required this.scrollController,
  });

  final CarinaEntitlement entitlement;
  final CarinaPurchaseService purchases;
  final MonetizationConfig config;
  final CarinaSlots? slots;

  /// The sheet's own controller, which the body's scrollable must drive.
  final ScrollController scrollController;

  /// The context the paywall opens over, because this sheet pops first.
  final BuildContext callerContext;

  @override
  State<_SettingsContent> createState() => _SettingsContentState();
}

class _SettingsContentState extends State<_SettingsContent> {
  late final StreamSubscription<PurchaseState> _purchaseSub;
  late PurchaseState _state = widget.purchases.state;

  @override
  void initState() {
    super.initState();
    _purchaseSub = widget.purchases.stateStream.listen((state) {
      if (mounted) setState(() => _state = state);
    });
  }

  @override
  void dispose() {
    _purchaseSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    final colors = context.carinaColors;
    final entitled =
        widget.config.entitlementOverride ?? widget.entitlement.isEntitled;

    return CarinaBottomSheet(
      title: l10n.monetizationSectionTitle,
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
            Row(
              children: [
                Text(
                  l10n.monetizationStatusLabel,
                  style: CarinaTypography.subheadline,
                ),
                const Spacer(),
                Text(
                  entitled
                      ? l10n.monetizationStatusUnlocked
                      : l10n.monetizationStatusFree,
                  style: CarinaTypography.body.copyWith(
                    color: entitled
                        ? colors.systemGreen
                        : colors.secondaryLabel,
                  ),
                ),
              ],
            ),
            const SizedBox(height: CarinaSpacing.lg),
            for (final feature in widget.config.paywallFeatures)
              _FeatureItem(label: feature.label),
            const SizedBox(height: CarinaSpacing.xl),
            if (!entitled) ...[
              CarinaButton.primary(
                label: l10n.monetizationPaywallPurchaseButton,
                onPressed: _openPaywall,
              ),
              const SizedBox(height: CarinaSpacing.sm),
              CarinaButton.text(
                label: l10n.monetizationRestorePurchasesAction,
                onPressed: _restore,
                isLoading: _state == PurchaseState.restoring,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openPaywall() {
    Navigator.of(context).pop();
    unawaited(
      CarinaPaywall.show(
        widget.callerContext,
        purchases: widget.purchases,
        config: (_) => widget.config,
        slots: widget.slots,
      ),
    );
  }

  Future<void> _restore() async {
    final l10n = context.carinaL10n;
    // Captured before the await: the sheet may be gone by the time the store
    // answers, and the toast still has to land somewhere.
    final overlay = Overlay.of(context);
    final restored = await widget.purchases.restorePurchases();
    CarinaToast.showIn(
      overlay,
      message: restored
          ? l10n.monetizationRestoreSuccessToast
          : l10n.monetizationRestoreNotFoundToast,
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: CarinaSpacing.xs),
    child: Row(
      children: [
        Icon(
          Icons.check_circle_outline,
          size: 18,
          color: context.carinaColors.primary,
        ),
        const SizedBox(width: CarinaSpacing.sm),
        Expanded(child: Text(label, style: CarinaTypography.body)),
      ],
    ),
  );
}
