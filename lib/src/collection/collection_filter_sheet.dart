import 'package:flutter/material.dart';

import '../design_system/components/bottom_sheet.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import 'collection_filter.dart';

/// Lets the user toggle which of a dimension's values apply to one item.
///
/// The chip row filters a collection by one value; this picks several and
/// hands them back. Both read their wording and their value list from the same
/// [CollectionFilterDimension], so an app declares a dimension once and gets
/// both affordances over it.
///
/// Confirming an empty selection is meaningful: it clears every assignment.
///
/// Present it through [CarinaBottomSheet.show], whose builder supplies the
/// [scrollController] the list must use:
///
/// ```dart
/// CarinaBottomSheet.show(
///   context: context,
///   builder: (controller) => CollectionFilterSheet<Genre>(
///     scrollController: controller,
///     dimension: genres,
///     title: context.l10n.assignGenre,
///     confirmLabel: context.l10n.commonDone,
///     initialSelection: book.genres,
///     onConfirmed: repository.setGenres,
///   ),
/// );
/// ```
class CollectionFilterSheet<V> extends StatefulWidget {
  /// Offers every value [dimension] declares, with [initialSelection] ticked.
  const CollectionFilterSheet({
    required this.scrollController,
    required this.dimension,
    required this.title,
    required this.confirmLabel,
    required this.initialSelection,
    required this.onConfirmed,
    super.key,
  });

  /// The controller [CarinaBottomSheet.show] handed the builder, so dragging
  /// the sheet and scrolling the list work together.
  final ScrollController scrollController;

  /// Where the offered values and their wording come from.
  final CollectionFilterDimension<V> dimension;

  /// The sheet's heading, already localized. The app's words: carina does not
  /// know what is being assigned.
  final String title;

  /// Wording of the confirm action, already localized. Also the app's: this
  /// sheet reads as "Done" in one product and "Apply" in another.
  final String confirmLabel;

  /// The values already applied to the item.
  final Set<V> initialSelection;

  /// Called with every value ticked at the moment the user confirmed. An
  /// empty list means the item keeps none of them.
  final ValueChanged<List<V>> onConfirmed;

  @override
  State<CollectionFilterSheet<V>> createState() =>
      _CollectionFilterSheetState<V>();
}

class _CollectionFilterSheetState<V> extends State<CollectionFilterSheet<V>> {
  late final Set<V> _selected = {...widget.initialSelection};

  void _toggle(V value) => setState(() {
    if (!_selected.remove(value)) _selected.add(value);
  });

  void _confirm() {
    Navigator.pop(context);
    widget.onConfirmed(_selected.toList());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final sorted = widget.dimension.sortedValues(context);

    return CarinaBottomSheet(
      title: widget.title,
      trailing: TextButton(
        onPressed: _confirm,
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          padding: const EdgeInsets.symmetric(
            horizontal: CarinaSpacing.md,
            vertical: CarinaSpacing.sm,
          ),
          textStyle: CarinaTypography.body,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(widget.confirmLabel),
      ),
      content: ListView.builder(
        controller: widget.scrollController,
        itemCount: sorted.length,
        itemBuilder: (context, index) => _ValueRow(
          label: widget.dimension.valueLabel(context, sorted[index]),
          isSelected: _selected.contains(sorted[index]),
          onTap: () => _toggle(sorted[index]),
        ),
      ),
    );
  }
}

/// One togglable row. Private and inline: a single caller, no coupling
/// reduced, and it reads the same either way.
class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: CarinaSpacing.minTouchTarget,
          padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: CarinaTypography.body.copyWith(color: colors.label),
              ),
              if (isSelected)
                Icon(Icons.check, size: 16, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
