import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design_system/components/filter_menu.dart';
import '../layout/adaptive_layout.dart';
import '../layout/carina_breakpoints.dart';
import 'catalog_source_sheet.dart';
import 'catalog_switcher_list.dart';

/// Opens the list of saved sources over whatever is on screen.
///
/// In the single-column band it is a sheet; in the wide bands, a menu hung off
/// the control that opened it. The band comes from the layout facet — the same
/// window width that picks the host — and no second threshold is written here.
/// No anchor means no menu: a caller that cannot say where the control is gets
/// the sheet.
///
/// Dismissal differs by container, on purpose. The sheet is a route, so a
/// platform back closes it. The menu is an overlay entry, like every other
/// menu: it closes on a tap outside, on a choice, and when its host goes away.
abstract final class CatalogSwitcher {
  /// Shows [records] and calls [onChosen] with the row that was picked.
  static Future<void> show({
    required BuildContext context,
    required ValueListenable<List<CatalogSourceRecord>> records,
    required ValueChanged<CatalogSourceRecord> onChosen,
    GlobalKey? anchorKey,
    ValueChanged<CatalogSourceRecord>? onRemove,
    String? removeTooltip,
    CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
  }) async {
    final anchor = _anchorRect(anchorKey);
    if (anchor == null ||
        AdaptiveLayout.of(context, breakpoints: breakpoints).isSingleColumn) {
      final chosen = await CatalogSourceSheet.show(
        context: context,
        records: records,
        onRemove: onRemove,
        removeTooltip: removeTooltip,
      );
      if (chosen != null) onChosen(chosen);
      return;
    }

    // `show()` hands back the callback that removes the overlay entry, and the
    // rows need it before they have been built.
    late final VoidCallback dismiss;
    dismiss = CarinaFilterMenu.show(
      context: context,
      buttonPosition: anchor,
      // As wide as the rail the source's name stands in: the card hangs off
      // that name, and the layout facet owns every width in this facet.
      width: breakpoints.railWidth,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * _menuHeightFraction,
          ),
          child: CatalogSwitcherList(
            records: records,
            onRemove: onRemove,
            removeTooltip: removeTooltip,
            onChosen: (record) {
              dismiss();
              onChosen(record);
            },
          ),
        ),
      ],
    );
  }

  /// How much of the window the menu may take before its rows scroll.
  static const double _menuHeightFraction = 0.6;

  static Rect? _anchorRect(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
