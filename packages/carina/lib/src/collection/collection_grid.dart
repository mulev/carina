import 'package:flutter/material.dart';

import '../items/carina_item.dart';
import '../layout/tile_grid_delegate.dart';
import 'cards/carina_item_tile.dart';
import 'collection_view.dart';

/// The collection as a reflowing grid of covers.
///
/// It states the one thing it owns — tiles, reflowing — and asks the layout
/// facet for the geometry. It names no tile width, no column count and no
/// window threshold: those are the layout facet's, down to its defaults.
class CollectionGrid<T extends CarinaItem> extends CollectionView<T> {
  /// Declares a grid over [items].
  const CollectionGrid({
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
  }) => CarinaItemTile(
    title: item.title,
    subtitle: item.subtitle,
    cover: item.cover,
    kind: item.kind,
    isEditMode: isEditMode,
    onTap: onTap,
  );

  @override
  Widget buildLayout(
    BuildContext context,
    int count,
    IndexedWidgetBuilder cellBuilder,
  ) {
    final isEditing = selection?.isEditing ?? false;
    // The box this grid was given, not the window: the shell's grid slot when
    // the shell put it there, the whole window when an app placed it itself.
    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        gridDelegate: tileGridDelegate(
          constraints.maxWidth,
          tileExtent: (tileWidth) =>
              tileWidth / CarinaItemTile.coverAspectRatio +
              CarinaItemTile.stripHeight(context, isEditMode: isEditing),
        ),
        itemCount: count,
        itemBuilder: cellBuilder,
      ),
    );
  }
}
