import 'package:flutter/material.dart';

import '../design_system/theme/spacing.dart';
import '../items/carina_item.dart';
import 'cards/carina_item_row.dart';
import 'collection_view.dart';

/// The collection as full-width rows.
///
/// Same props, same selection, same menu as the grid: an app switches
/// presentation by constructing the other class.
class CollectionList<T extends CarinaItem> extends CollectionView<T> {
  /// Declares a list over [items].
  const CollectionList({
    required super.items,
    required super.actions,
    required super.onOpen,
    super.key,
    super.selection,
    super.placeholders,
    super.emptyState,
    super.onRefresh,
    super.firstCellKey,
  });

  @override
  Widget buildCard(
    BuildContext context,
    T item, {
    required bool isEditMode,
    required VoidCallback onTap,
  }) => CarinaItemRow(
    title: item.title,
    subtitle: item.subtitle,
    cover: item.cover,
    kind: item.kind,
    onTap: onTap,
  );

  @override
  Widget buildLayout(
    BuildContext context,
    int count,
    IndexedWidgetBuilder cellBuilder,
  ) => ListView.separated(
    itemCount: count,
    itemBuilder: cellBuilder,
    separatorBuilder: (_, _) => const SizedBox(height: CarinaSpacing.sm),
  );
}
