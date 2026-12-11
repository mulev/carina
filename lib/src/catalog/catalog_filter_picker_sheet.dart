import 'package:flutter/material.dart';

import '../design_system/components/bottom_sheet.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// One row of a picker.
///
/// [value] is null on the leading "no narrowing" row — the state every picker
/// opens in, and the only way back to it from inside the picker itself.
@immutable
class CatalogFilterOption<T> {
  /// Declares a row offering [value] under [label].
  const CatalogFilterOption({required this.value, required this.label});

  /// What answering with this row means. Null drops the answer.
  final T? value;

  /// The row's words, already in the reader's language.
  final String label;
}

/// One filter question's answers, as a list.
///
/// A list and not a wheel: a wheel shows three rows of many and fires on every
/// settle, which is why scrolling a language dial sent a request per settle.
/// This sheet sends nothing until a row is tapped — it returns through
/// [Navigator.pop], and scrolling returns nothing.
class CatalogFilterPickerSheet<T> extends StatefulWidget {
  /// Offers [options] under [header].
  const CatalogFilterPickerSheet({
    required this.header,
    required this.options,
    required this.scrollController,
    super.key,
    this.footnote,
    this.selected,
    this.openOnIndex = 0,
  });

  /// The height of one row, fixed so the list can be opened on a row without
  /// a measuring pass.
  static const double rowExtent = CarinaSpacing.minTouchTarget;

  /// The first line: which of the two mechanisms will answer this question.
  final String header;

  /// A line under the list, or null. The app's words.
  final String? footnote;

  /// Always headed by the no-narrowing row, so a source offering two kinds
  /// draws three rows.
  final List<CatalogFilterOption<T>> options;

  /// The answer in force, ticked in the list.
  final T? selected;

  /// The row the list opens on, counted over [options] — so on the language
  /// picker it is `1 + languageCodes.indexOf(deviceLanguageCode)`, the leading
  /// row taking index 0, and 0 when the device's language is not one the
  /// source answers to. Opening on that row is all the device locale is
  /// allowed to do: it never narrows a load.
  final int openOnIndex;

  /// The sheet's own drag controller.
  final ScrollController scrollController;

  /// Completes with the row that was tapped, or null when the sheet was
  /// dismissed.
  ///
  /// Returning the row rather than its value is what keeps "no narrowing" — a
  /// row whose [CatalogFilterOption.value] is null — distinguishable from
  /// "closed without choosing".
  static Future<CatalogFilterOption<T>?> show<T>({
    required BuildContext context,
    required String header,
    required List<CatalogFilterOption<T>> options,
    String? footnote,
    T? selected,
    int openOnIndex = 0,
  }) => CarinaBottomSheet.show<CatalogFilterOption<T>>(
    context: context,
    builder: (scrollController) => CatalogFilterPickerSheet<T>(
      header: header,
      options: options,
      footnote: footnote,
      selected: selected,
      openOnIndex: openOnIndex,
      scrollController: scrollController,
    ),
  );

  @override
  State<CatalogFilterPickerSheet<T>> createState() =>
      _CatalogFilterPickerSheetState<T>();
}

class _CatalogFilterPickerSheetState<T>
    extends State<CatalogFilterPickerSheet<T>> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.scrollController.hasClients) return;
      final target = widget.openOnIndex * CatalogFilterPickerSheet.rowExtent;
      widget.scrollController.jumpTo(
        target.clamp(0.0, widget.scrollController.position.maxScrollExtent),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return CarinaBottomSheet(
      titleWidget: Text(
        widget.header,
        style: CarinaTypography.footnote.copyWith(color: colors.secondaryLabel),
      ),
      content: ListView.builder(
        controller: widget.scrollController,
        itemExtent: CatalogFilterPickerSheet.rowExtent,
        itemCount: widget.options.length,
        itemBuilder: (context, index) => _row(context, widget.options[index]),
      ),
      footer: widget.footnote == null
          ? null
          : Padding(
              padding: const EdgeInsets.all(CarinaSpacing.lg),
              child: Text(
                widget.footnote!,
                style: CarinaTypography.footnote.copyWith(
                  color: colors.secondaryLabel,
                ),
              ),
            ),
    );
  }

  Widget _row(BuildContext context, CatalogFilterOption<T> option) {
    final colors = context.carinaColors;
    final chosen = option.value == widget.selected;
    return InkWell(
      onTap: () => Navigator.of(context).pop(option),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option.label,
                style: CarinaTypography.body.copyWith(
                  color: chosen ? colors.primary : colors.label,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (chosen) Icon(Icons.check, size: 18, color: colors.primary),
          ],
        ),
      ),
    );
  }
}
