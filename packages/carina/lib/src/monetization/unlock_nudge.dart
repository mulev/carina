import 'package:flutter/material.dart';

import '../design_system/components/button.dart';
import '../design_system/components/dialog.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'entitlement.dart';
import 'monetization_config.dart';

/// Offers the unlock once the user has finished something worth finishing.
///
/// The donor called this the post-reading nudge; "reading" is the app's word,
/// and the generic moment is "the user just finished something". Where that
/// moment is, is the app's call — this only decides whether to ask.
abstract final class UnlockNudge {
  /// Asks, unless the user is already entitled.
  ///
  /// [showPaywall] is how the call to action opens the paywall: the caller
  /// holds the purchase service, so it also holds this. It is what makes the
  /// nudge testable without a store.
  static Future<void> show(
    BuildContext context, {
    required CarinaEntitlement entitlement,
    required Future<bool> Function(BuildContext context) showPaywall,
    MonetizationConfig config = const MonetizationConfig(),
  }) async {
    final entitled = config.entitlementOverride ?? entitlement.isEntitled;
    if (entitled) return;

    final l10n = context.carinaL10n;
    // The CTA pushes the paywall from inside the dialog's own callback, so the
    // dialog's future resolves while the sheet is the top-most route. Holding
    // that sheet's future here, and awaiting it below, is what makes `show`
    // mean "the offer is finished": a caller that pops its own route next then
    // finds its own route on top rather than the paywall.
    Future<bool>? paywall;
    await CarinaDialog.show<void>(
      context: context,
      title: l10n.monetizationUnlockNudgeTitle,
      content: Text(
        l10n.monetizationUnlockNudgeBody,
        style: CarinaTypography.body,
      ),
      actionsLayout: CarinaDialogActionsLayout.stacked,
      actions: [
        CarinaButton.primary(
          label: l10n.monetizationUnlockNudgeCta,
          onPressed: () {
            Navigator.of(context).pop();
            paywall = showPaywall(context);
          },
        ),
        CarinaButton.text(
          label: l10n.monetizationUnlockNudgeDismiss,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
    await paywall;
  }
}
