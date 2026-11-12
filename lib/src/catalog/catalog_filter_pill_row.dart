import 'package:flutter/material.dart';

import '../design_system/theme/spacing.dart';
import '../items/item_kind.dart';
import '../l10n/carina_l10n_context.dart';
import '../l10n/language_display.dart';
import 'catalog_filter_offer.dart';
import 'catalog_filter_picker_sheet.dart';
import 'catalog_filter_pill.dart';

/// A line under the kind picker's list, in the app's own words.
///
/// [offer] is what this source can be asked and [sourceTitle] its own name,
/// so an app can say something about what the source does *not* hold — which
/// is only ever safe where the record says it is complete.
typedef CatalogKindFootnote =
    String? Function(CatalogFilterOffer offer, String sourceTitle);

/// The filter questions one source can be asked, as pills.
///
/// It **wraps**: two answered pills in a fixed row overflow a 360-point phone,
/// and the source's own words are never abbreviated to fit.
///
/// The row takes no host assumptions — the front page mounts it under the ways
/// in, and the rail mounts the same widget — so it owns no padding of its own.
class CatalogFilterPillRow extends StatelessWidget {
  /// Draws the pills [offer] allows.
  const CatalogFilterPillRow({
    required this.offer,
    required this.sourceTitle,
    required this.onLanguageChanged,
    required this.onKindChanged,
    super.key,
    this.languageAnswer,
    this.kindAnswer,
    this.deviceLanguageCode,
    this.kindFootnote,
  });

  /// What this source can be asked.
  final CatalogFilterOffer offer;

  /// The source's own title, verbatim and in full.
  final String sourceTitle;

  /// The chosen language code, or null while the question is unanswered.
  final String? languageAnswer;

  /// The chosen kind, or null while the question is unanswered.
  final ItemKind? kindAnswer;

  /// What the device's language is, which decides the row the language picker
  /// opens on and nothing else. Null opens on the no-narrowing row.
  final String? deviceLanguageCode;

  /// A line under the kind picker's list, in the app's words. Null draws none
  /// — carina knows nothing about formats a source does or does not hold.
  final String? kindFootnote;

  /// Answers the language question, or drops the answer with null.
  final ValueChanged<String?> onLanguageChanged;

  /// Answers the kind question, or drops the answer with null.
  final ValueChanged<ItemKind?> onKindChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    return Wrap(
      spacing: CarinaSpacing.sm,
      runSpacing: CarinaSpacing.sm,
      children: [
        if (offer.drawsLanguagePill)
          CatalogFilterPill(
            label: languageAnswer == null
                ? l10n.catalogPillAnyLanguage
                : l10n.catalogPillLanguageAnswer(
                    localizedLanguageName(context, languageAnswer!),
                  ),
            dropLabel: languageAnswer == null
                ? null
                : l10n.catalogPillAnyLanguage,
            onPressed: () => _openLanguagePicker(context),
            onDropped: languageAnswer == null
                ? null
                : () => onLanguageChanged(null),
          ),
        if (offer.drawsKindPill)
          CatalogFilterPill(
            label: kindAnswer == null
                ? l10n.catalogPillAnyKind
                : l10n.catalogPillKindAnswer(kindAnswer!.displayName),
            dropLabel: kindAnswer == null ? null : l10n.catalogPillAnyKind,
            onPressed: () => _openKindPicker(context),
            onDropped: kindAnswer == null ? null : () => onKindChanged(null),
          ),
      ],
    );
  }

  /// Which sentence the picker opens with — the source answering the whole
  /// question, or the app answering it over this screen.
  String _header(BuildContext context, CatalogFilterMechanism mechanism) =>
      mechanism.isSource
      ? context.carinaL10n.catalogPickerHeaderSourceAnswers(sourceTitle)
      : context.carinaL10n.catalogPickerHeaderAppAnswers;

  Future<void> _openLanguagePicker(BuildContext context) async {
    final l10n = context.carinaL10n;
    final named = [
      for (final code in offer.languageCodes)
        (code: code, name: localizedLanguageName(context, code)),
    ]..sort((a, b) => a.name.compareTo(b.name));
    final chosen = await CatalogFilterPickerSheet.show<String>(
      context: context,
      header: _header(context, offer.languageMechanism),
      options: [
        CatalogFilterOption<String>(
          value: null,
          label: l10n.catalogPillAnyLanguage,
        ),
        for (final language in named)
          CatalogFilterOption<String>(
            value: language.code,
            label: language.name,
          ),
      ],
      selected: languageAnswer,
      openOnIndex: deviceLanguageCode == null
          ? 0
          : 1 +
                named.indexWhere(
                  (language) => language.code == deviceLanguageCode,
                ),
    );
    if (chosen != null) onLanguageChanged(chosen.value);
  }

  Future<void> _openKindPicker(BuildContext context) async {
    final l10n = context.carinaL10n;
    final chosen = await CatalogFilterPickerSheet.show<ItemKind>(
      context: context,
      header: _header(context, offer.kindMechanism),
      footnote: kindFootnote,
      options: [
        CatalogFilterOption<ItemKind>(
          value: null,
          label: l10n.catalogPillAnyKind,
        ),
        for (final kind in offer.kinds)
          CatalogFilterOption<ItemKind>(value: kind, label: kind.displayName),
      ],
      selected: kindAnswer,
    );
    if (chosen != null) onKindChanged(chosen.value);
  }
}
