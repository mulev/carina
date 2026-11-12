import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../items/carina_item.dart';
import 'collection_selection.dart';
import 'item_action.dart';
import 'item_context_menu.dart';

/// The shared body of every collection presentation.
///
/// It owns the cell, never the layout — the same division Flutter makes
/// between `ScrollView` and its `GridView` / `ListView` subclasses, which is
/// why an app can swap presentation without the view forgetting its selection.
abstract class CollectionView<T extends CarinaItem> extends StatefulWidget {
  /// Declares a collection of [items] whose cells route through [onOpen] and
  /// offer [actions].
  const CollectionView({
    required this.items,
    required this.actions,
    required this.onOpen,
    super.key,
    this.selection,
    this.placeholders = const [],
    this.emptyState,
    this.onRefresh,
    this.firstCellKey,
  });

  /// The items this collection draws, in the order it draws them.
  final List<T> items;

  /// What a long press offers for one item. The app's list, start to finish.
  final ItemActionsBuilder<T> actions;

  /// A plain tap, outside edit mode.
  final ValueChanged<T> onOpen;

  /// Edit mode and its selection. Null makes the collection read-only.
  final CollectionSelection? selection;

  /// Cells drawn before the items — an import in flight, a download, a failure
  /// awaiting retry. Carina places them first; the app draws them.
  final List<Widget> placeholders;

  /// Drawn in place of the collection when it holds nothing at all.
  final Widget? emptyState;

  /// Pull-to-refresh. Null renders no indicator.
  final RefreshCallback? onRefresh;

  /// Keys the first **item** cell so a guidance overlay can measure and point
  /// at it.
  ///
  /// Never a placeholder and never a cell in edit mode: a lesson about the
  /// first item has to keep its anchor while an import or a failed download
  /// sits at the head of the collection, and a lesson about the long-press
  /// menu must not point at a cell whose menu has stood down.
  final GlobalKey? firstCellKey;

  /// The card this presentation lays out: a tile for the grid, a row for the
  /// list. Neither knows about selection.
  Widget buildCard(
    BuildContext context,
    T item, {
    required bool isEditMode,
    required VoidCallback onTap,
  });

  /// Lays [count] cells out. The only thing a presentation owns.
  Widget buildLayout(
    BuildContext context,
    int count,
    IndexedWidgetBuilder cellBuilder,
  );

  @override
  State<CollectionView<T>> createState() => CollectionViewState<T>();
}

/// Builds every cell of a [CollectionView] and routes its gestures.
class CollectionViewState<T extends CarinaItem>
    extends State<CollectionView<T>> {
  @override
  void initState() {
    super.initState();
    widget.selection?.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant CollectionView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.selection, widget.selection)) {
      oldWidget.selection?.removeListener(_onSelectionChanged);
      widget.selection?.addListener(_onSelectionChanged);
    }
  }

  @override
  void dispose() {
    widget.selection?.removeListener(_onSelectionChanged);
    super.dispose();
  }

  void _onSelectionChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.placeholders.length + widget.items.length;
    if (count == 0) {
      return widget.emptyState ?? const SizedBox.shrink();
    }
    final body = widget.buildLayout(context, count, _buildCell);
    final onRefresh = widget.onRefresh;
    return onRefresh == null
        ? body
        : RefreshIndicator(onRefresh: onRefresh, child: body);
  }

  Widget _buildCell(BuildContext context, int index) {
    if (index < widget.placeholders.length) {
      return widget.placeholders[index];
    }
    final item = widget.items[index - widget.placeholders.length];
    final selection = widget.selection;
    final isEditing = selection?.isEditing ?? false;

    final card = widget.buildCard(
      context,
      item,
      isEditMode: isEditing,
      onTap: () {
        if (isEditing) {
          selection!.toggle(item.id);
        } else {
          widget.onOpen(item);
        }
      },
    );
    // Selection is drawn here, not by the card: which items are picked is the
    // collection's state, and the cards carry no selection parameter because
    // neither donor has one.
    final selected = isEditing && selection!.isSelected(item.id);
    final drawn = !selected
        ? card
        : Stack(
            fit: StackFit.passthrough,
            children: [
              card,
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: context.carinaColors.primary.withValues(alpha: 0.24),
                  ),
                ),
              ),
              Positioned(
                top: CarinaSpacing.xs,
                right: CarinaSpacing.xs,
                child: Icon(
                  CupertinoIcons.checkmark_circle_fill,
                  color: context.carinaColors.primary,
                ),
              ),
            ],
          );

    // Edit mode is the selection's gesture. The menu would fight it for the
    // same long press, so it stands down.
    final cell = isEditing
        ? drawn
        : ItemContextMenu(actions: widget.actions(item), child: drawn);

    // The first *item*, never the placeholder above it, and never while the
    // menu has stood down: a guidance lesson teaches a gesture this cell
    // answers.
    final key = isEditing || index != widget.placeholders.length
        ? null
        : widget.firstCellKey;
    // The key goes on a KeyedSubtree *around* the menu, never inside it: the
    // menu builds its child in three tree locations at once and a GlobalKey in
    // there trips "Multiple widgets used the same GlobalKey".
    return key == null ? cell : KeyedSubtree(key: key, child: cell);
  }
}
