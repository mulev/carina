import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design_system/components/bottom_sheet.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_switcher_list.dart';

/// The saved-source list in sheet chrome, for a host with nothing to anchor
/// a menu to.
abstract final class CatalogSourceSheet {
  /// Raises the list as a modal sheet, completing with the row that was
  /// picked, or null when the sheet was dismissed.
  static Future<CatalogSourceRecord?> show({
    required BuildContext context,
    required ValueListenable<List<CatalogSourceRecord>> records,
    ValueChanged<CatalogSourceRecord>? onRemove,
    String? removeTooltip,
  }) => CarinaBottomSheet.show<CatalogSourceRecord>(
    context: context,
    builder: (scrollController) => CarinaBottomSheet(
      title: context.carinaL10n.catalogSwitcherTitle,
      content: CatalogSwitcherList(
        records: records,
        scrollController: scrollController,
        onRemove: onRemove,
        removeTooltip: removeTooltip,
        // The sheet is a route, so choosing a row is what pops it.
        onChosen: (record) => Navigator.of(context).pop(record),
      ),
    ),
  );
}
