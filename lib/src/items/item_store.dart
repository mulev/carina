import 'carina_item.dart';
import 'item_sort.dart';

/// Maps between an app's item type and a database row.
///
/// The app's extra columns are carried here: [toRow] emits them, [fromRow]
/// reads them back into the app's own typed fields. Carina never looks inside
/// the map.
abstract interface class ItemRowCodec<T extends CarinaItem> {
  /// Builds an item from a stored row.
  ///
  /// A row may carry columns the codec did not emit — a query adds its own —
  /// so read by name rather than by position.
  T fromRow(Map<String, Object?> row);

  /// Renders [item] as the row to store.
  Map<String, Object?> toRow(T item);
}

/// What carina's item consumers program against.
///
/// Declared apart from the sqflite implementation because an app may back it
/// with anything — and because carina's own facets (acquisition, progress)
/// depend on this and not on SQLite.
abstract interface class CarinaItemStore<T extends CarinaItem> {
  /// Every item, ordered.
  ///
  /// [where] is the app's own SQL predicate over its own columns; [whereArgs]
  /// is why it is safe to accept one.
  Future<List<T>> all({ItemSort sort, String? where, List<Object?>? whereArgs});

  /// Relevance-ordered title and subtitle search.
  Future<List<T>> search(
    String query, {
    ItemSort sort,
    String? where,
    List<Object?>? whereArgs,
  });

  /// The item with this [id], or null.
  Future<T?> byId(String id);

  /// How many items match.
  ///
  /// Carina never interprets the number. An app that gates on a count composes
  /// the rule itself — the donor's `UnlockService._checkExistingBooks()` runs
  /// `SELECT COUNT(*) FROM books` inside its paywall, which is a monetization
  /// rule reaching into the library's table.
  Future<int> count({String? where, List<Object?>? whereArgs});

  /// Stores [item].
  Future<void> add(T item);

  /// Writes [values] onto one item's row, coalescing high-frequency writes.
  ///
  /// Returns true when the row was written, false when the call was redundant
  /// or premature. Pass [force] at a moment whose state has to survive the app
  /// dying.
  Future<bool> update(String id, Map<String, Object?> values, {bool force});

  /// Deletes the item with this [id].
  Future<void> remove(String id);

  /// Closes the database. A later call reopens it.
  Future<void> close();
}
