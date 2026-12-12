/// Carina's collection surface: the cards an item renders as, the view that
/// lists them and the chrome around it.
///
/// The type parameter lives at the collection boundary; these cards take plain
/// values, never an item model. The chrome's three dimensions — sort, filter
/// and search — are app-declared: carina ships the affordance, the app ships
/// its content.
library;

export 'src/collection/cards/carina_item_row.dart';
export 'src/collection/cards/carina_item_tile.dart';
export 'src/collection/cards/generated_cover_art.dart';
export 'src/collection/cards/item_kind_chip.dart';
export 'src/collection/cards/item_row_cover.dart';
export 'src/collection/cards/item_row_metadata.dart';
export 'src/collection/cards/item_tile_cover.dart';
export 'src/collection/cards/item_tile_edit_fields.dart';
export 'src/collection/collection_app_bar.dart';
export 'src/collection/collection_fab.dart';
export 'src/collection/collection_filter.dart';
export 'src/collection/collection_filter_chips.dart';
export 'src/collection/collection_filter_sheet.dart';
export 'src/collection/collection_grid.dart';
export 'src/collection/collection_list.dart';
export 'src/collection/collection_selection.dart';
export 'src/collection/collection_sort.dart';
export 'src/collection/collection_sort_controller.dart';
export 'src/collection/collection_sort_menu.dart';
export 'src/collection/collection_sort_preferences.dart';
export 'src/collection/collection_search_controller.dart';
export 'src/collection/collection_view.dart';
export 'src/collection/item_action.dart';
export 'src/collection/item_context_menu.dart';
