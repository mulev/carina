import 'package:flutter/material.dart';

import '../../l10n/carina_localizations.dart';
import '../design_system/components/bottom_sheet.dart';
import '../design_system/components/button.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../items/carina_item.dart';
import '../items/item_import_result.dart';
import '../l10n/carina_l10n_context.dart';
import 'item_import_pipeline.dart';

/// What the user did with the sheet, so a dismissal is distinguishable from
/// an action that popped it.
enum _SheetAction { openExisting, addAnyway }

/// Asks what to do about an item the collection already holds.
///
/// Three ways out: open what is already there, add the incoming copy anyway,
/// or walk away — which deletes the copy the pipeline set aside. Carina shows
/// the sheet; which of the three the app wanted is the app's business, and
/// [resolve] is the version that answers it in one call.
class DuplicateItemSheet extends StatelessWidget {
  /// Reports a duplicate of [existingTitle] at [confidence].
  ///
  /// [bodyOverride] replaces the confidence sentence with the app's own —
  /// "you already have this in a better format" needs knowledge of the format
  /// that carina does not have. It never removes an action.
  const DuplicateItemSheet({
    required this.existingTitle,
    required this.onOpenExisting,
    required this.onAddAnyway,
    required this.onCancel,
    super.key,
    this.confidence = DuplicateConfidence.definitive,
    this.bodyOverride,
    this.scrollController,
  });

  /// Title of the item already in the collection.
  final String existingTitle;

  /// How sure the duplicate check was.
  final DuplicateConfidence confidence;

  /// The app's own sentence in place of the confidence one, or null.
  final String? bodyOverride;

  /// The controller [CarinaBottomSheet.show] handed the builder, which the
  /// scrollable inside the sheet must drive for the drag to work.
  final ScrollController? scrollController;

  /// Called when the user chose the item already in the collection.
  final VoidCallback onOpenExisting;

  /// Called when the user added the incoming copy anyway.
  final Future<void> Function() onAddAnyway;

  /// Called when the user dismissed the sheet without choosing.
  final Future<void> Function() onCancel;

  /// Shows the sheet, calling [onCancel] when it is dismissed unanswered.
  static Future<void> show({
    required BuildContext context,
    required String existingTitle,
    required VoidCallback onOpenExisting,
    required Future<void> Function() onAddAnyway,
    required Future<void> Function() onCancel,
    DuplicateConfidence confidence = DuplicateConfidence.definitive,
    String? bodyOverride,
  }) async {
    final action = await CarinaBottomSheet.show<_SheetAction>(
      context: context,
      initialChildSize: 0.45,
      minChildSize: 0.4,
      maxChildSize: 0.6,
      builder: (scrollController) => DuplicateItemSheet(
        existingTitle: existingTitle,
        onOpenExisting: onOpenExisting,
        onAddAnyway: onAddAnyway,
        onCancel: onCancel,
        confidence: confidence,
        bodyOverride: bodyOverride,
        scrollController: scrollController,
      ),
    );

    // Nothing popped the sheet, so the user swiped it away or tapped outside.
    if (action == null) await onCancel();
  }

  /// Shows the sheet for [duplicate] and reports what the user chose.
  ///
  /// Returns [duplicate] itself when they opened what was already there,
  /// the import [pipeline] finalized when they added anyway, and null when
  /// they dismissed — by which point the pending copy is already deleted.
  ///
  /// This is the glue every app writes otherwise: the duplicate arm of an
  /// import, with the pipeline calls in the right order.
  static Future<ItemImportResult<T>?> resolve<T extends CarinaItem>(
    BuildContext context, {
    required ItemImportDuplicate<T> duplicate,
    required ItemImportPipeline<T> pipeline,
    required VoidCallback onOpenExisting,
    String? bodyOverride,
  }) async {
    ItemImportResult<T>? outcome;
    await show(
      context: context,
      existingTitle: duplicate.existingItem.title,
      onOpenExisting: () {
        outcome = duplicate;
        onOpenExisting();
      },
      onAddAnyway: () async {
        outcome = await pipeline.finalizePending(duplicate);
      },
      onCancel: () => pipeline.cancelPending(duplicate),
      confidence: duplicate.confidence,
      bodyOverride: bodyOverride,
    );
    return outcome;
  }

  String _body(CarinaLocalizations l10n) =>
      bodyOverride ??
      switch (confidence) {
        DuplicateConfidence.definitive => l10n.acquisitionDuplicateSheetBody,
        DuplicateConfidence.high =>
          l10n.acquisitionDuplicateSheetBodyHighConfidence,
        DuplicateConfidence.low =>
          l10n.acquisitionDuplicateSheetBodyLowConfidence,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    return CarinaBottomSheet(
      title: l10n.acquisitionDuplicateSheetTitle,
      content: SingleChildScrollView(
        controller: scrollController,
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
              _body(l10n),
              style: CarinaTypography.body.copyWith(
                color: context.carinaColors.secondaryLabel,
              ),
            ),
            const SizedBox(height: CarinaSpacing.lg),
            CarinaButton.primary(
              label: l10n.acquisitionDuplicateOpen(existingTitle),
              onPressed: () {
                Navigator.of(context).pop(_SheetAction.openExisting);
                onOpenExisting();
              },
            ),
            const SizedBox(height: CarinaSpacing.sm),
            CarinaButton.secondary(
              label: l10n.acquisitionDuplicateAddAnyway,
              onPressed: () async {
                await onAddAnyway();
                if (context.mounted) {
                  Navigator.of(context).pop(_SheetAction.addAnyway);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
