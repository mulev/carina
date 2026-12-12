import 'package:flutter/material.dart';

import '../design_system/components/app_bar.dart';
import '../design_system/components/icon_button.dart';
import '../l10n/carina_l10n_context.dart';
import 'collection_search_controller.dart';
import 'collection_sort.dart';
import 'collection_sort_controller.dart';
import 'collection_sort_menu.dart';

/// A collection's app bar in its browse, search and selection modes.
///
/// Browse and search are one mode with two faces, as they are in the design
/// system's own bar: the search field replaces the title and the sort button
/// stays put. Selection replaces the whole bar.
///
/// Carina owns that a selection mode replaces the bar; the app owns what its
/// two actions say and do, because "delete all" is fablum's word for it and
/// another product's is "archive".
class CollectionAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Builds a bar over [search] and [sort].
  const CollectionAppBar({
    required this.search,
    required this.sort,
    required this.onSortSelected,
    super.key,
    this.selectionMode = false,
    this.selectionLeading,
    this.selectionTrailing,
    this.searchHint,
    this.actions = const [],
  }) : assert(
         !selectionMode ||
             (selectionLeading != null && selectionTrailing != null),
         'a selection mode needs both of its slots filled',
       );

  /// Holds the query and whether the field is open. The bar edits it; the app
  /// listens to it and requeries.
  final CollectionSearchController search;

  /// Holds the spec the sort button opens a menu over.
  final CollectionSortController sort;

  /// Called with the field the user chose. Resolve it through
  /// [CollectionSortController.select], whose false answer means no requery is
  /// needed.
  final ValueChanged<CollectionSortField> onSortSelected;

  /// Whether the bar shows its two selection slots instead of browsing.
  final bool selectionMode;

  /// Leading slot of the selection mode — fablum's "Delete All".
  final Widget? selectionLeading;

  /// Trailing slot of the selection mode — fablum's "Done".
  final Widget? selectionTrailing;

  /// Placeholder in the search field. Defaults to carina's own `Search`.
  ///
  /// fablum passes "Search by title or author", which names the fields only
  /// the app knows it searches.
  final String? searchHint;

  /// Extra trailing actions, drawn after the sort button.
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => selectionMode
      ? CarinaAppBar.action(
          leadingAction: selectionLeading!,
          trailingAction: selectionTrailing!,
        )
      // Both controllers feed the bar, so both have to be able to rebuild it:
      // the query is edited here, but a sort chosen from the menu lands in the
      // controller first.
      : ListenableBuilder(
          listenable: Listenable.merge([search, sort]),
          builder: (context, _) => CarinaAppBar.withSearch(
            onSearchChanged: search.updateQuery,
            onSearchToggle: search.toggle,
            isSearchActive: search.isActive,
            searchQuery: search.query,
            searchHint: searchHint ?? context.carinaL10n.collectionSearchHint,
            actions: [
              _SortButton(sort: sort, onSelected: onSortSelected),
              ...actions,
            ],
          ),
        );
}

/// The button that opens the sort menu, anchored on its own render box.
///
/// Its own widget because the anchor is a measurement of the button, and only
/// a context below the bar's own build can take it.
class _SortButton extends StatelessWidget {
  const _SortButton({required this.sort, required this.onSelected});

  final CollectionSortController sort;
  final ValueChanged<CollectionSortField> onSelected;

  @override
  Widget build(BuildContext context) => CarinaIconButton(
    icon: Icons.tune,
    tooltip: context.carinaL10n.collectionSortTooltip,
    onPressed: () {
      final box = context.findRenderObject()! as RenderBox;
      CollectionSortMenu.show(
        context: context,
        buttonPosition: box.localToGlobal(Offset.zero) & box.size,
        fields: sort.fields,
        current: sort.spec,
        onSelected: onSelected,
      );
    },
  );
}
