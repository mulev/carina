/// Carina's collection surface: the cards an item renders as, the view that
/// lists them and the chrome around it.
///
/// The type parameter lives at the collection boundary; these cards take plain
/// values, never an item model. Phase 17 (view) and Phase 18 (chrome) add
/// their symbols to this same barrel.
library;

export 'src/collection/cards/carina_item_row.dart';
export 'src/collection/cards/carina_item_tile.dart';
export 'src/collection/cards/generated_cover_art.dart';
export 'src/collection/cards/item_kind_chip.dart';
export 'src/collection/cards/item_row_cover.dart';
export 'src/collection/cards/item_row_metadata.dart';
export 'src/collection/cards/item_tile_cover.dart';
export 'src/collection/cards/item_tile_edit_fields.dart';
