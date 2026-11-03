import 'package:flutter/material.dart';

import '../design_system/components/filter_menu.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import 'collection_sort.dart';

/// Opens a collection's sort dimensions as an anchored menu.
///
/// The donor packed four sections behind one button: sort, a dark-mode
/// switch, a premium row and a help row. Three of those are app content, so
/// only the sort section ports — and it rides on the design system's own
/// anchored card rather than Material's `showMenu`, which is what the rest of
/// carina's anchored menus already use.
abstract final class CollectionSortMenu {
  /// Shows [fields] anchored at [buttonPosition] and returns the callback that
  /// dismisses the menu.
  ///
  /// [onSelected] is handed the field the user chose, not a resolved spec: it
  /// is the caller that owns the spec, and [CollectionSortSpec.select] is what
  /// turns one into the other.
  static VoidCallback show({
    required BuildContext context,
    required Rect buttonPosition,
    required List<CollectionSortField> fields,
    required CollectionSortSpec current,
    required ValueChanged<CollectionSortField> onSelected,
  }) {
    late final VoidCallback dismiss;
    dismiss = CarinaFilterMenu.show(
      context: context,
      buttonPosition: buttonPosition,
      children: [
        for (final field in fields)
          _SortRow(
            field: field,
            current: current,
            onTap: () {
              dismiss();
              onSelected(field);
            },
          ),
      ],
    );
    return dismiss;
  }
}

/// One dimension's row: a check for the field in force, its wording, and the
/// direction choosing it would run in.
class _SortRow extends StatelessWidget {
  const _SortRow({
    required this.field,
    required this.current,
    required this.onTap,
  });

  final CollectionSortField field;
  final CollectionSortSpec current;
  final VoidCallback onTap;

  /// Width of the leading slot, so every label starts on the same column
  /// whether or not its row carries the check.
  static const double _checkSlot = 24;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final isSelected = field.id == current.field.id;
    // The arrow a row offers: the live direction on the field in force, that
    // field's own default on the others.
    final direction = isSelected ? current.direction : field.defaultDirection;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: CarinaSpacing.minTouchTarget,
        ),
        child: Row(
          children: [
            SizedBox(
              width: _checkSlot,
              child: isSelected
                  ? Icon(Icons.check, size: 20, color: colors.label)
                  : null,
            ),
            const SizedBox(width: CarinaSpacing.sm),
            Expanded(
              child: Text(
                field.label(context),
                style: CarinaTypography.body.copyWith(
                  color: colors.label,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (!field.directionLocked) ...[
              const SizedBox(width: CarinaSpacing.md),
              Text(
                direction.glyph,
                style: CarinaTypography.body.copyWith(
                  color: isSelected ? colors.label : colors.secondaryLabel,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
