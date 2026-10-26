import 'item_schema.dart';

/// A contract field a collection can be ordered by.
///
/// The app's own columns are not listed here — they are ordered by name
/// through [ItemSort.column], because carina does not know them.
enum ItemSortField {
  /// The item's primary label, compared case-insensitively.
  title,

  /// When the item entered the collection.
  addedAt,

  /// When the item was last opened.
  openedAt,
}

/// A requested item ordering, rendered as a validated SQL `ORDER BY` clause.
class ItemSort {
  /// Orders by one of carina's own [field]s.
  const ItemSort(ItemSortField field, {this.descending = false})
    : _field = field,
      _column = null;

  /// Orders by the column [name], which must be declared on the schema.
  ///
  /// This is how an app sorts by a field carina never heard of — the donor
  /// sorts its collection by `totalProgression` (`sort_option.dart:31-32`),
  /// which is an app column here.
  const ItemSort.column(String name, {this.descending = false})
    : _column = name,
      _field = null;

  /// Whether to order descending.
  final bool descending;

  final ItemSortField? _field;
  final String? _column;

  /// The `ORDER BY` body for this ordering, validated against [schema].
  ///
  /// Throws `ArgumentError` when the requested column is not declared, which
  /// is the only thing standing between a caller-supplied name and SQL: a
  /// column position takes no parameter, so the name is concatenated.
  String sqlOrderBy(ItemSchema schema) {
    final direction = descending ? 'DESC' : 'ASC';
    final column = _column;
    if (column != null) {
      if (!schema.hasColumn(column)) {
        throw ArgumentError.value(
          column,
          'column',
          'Not a column on the items table',
        );
      }
      return '$column $direction';
    }
    return switch (_field!) {
      // NOCASE matches the donor (`sort_option.dart:27`): without it SQLite
      // sorts by byte value, which files every lowercase title after every
      // uppercase one.
      ItemSortField.title => 'title COLLATE NOCASE $direction',
      ItemSortField.addedAt => 'addedAt $direction',
      // The donor pins this one to DESC whatever the caller asked
      // (`sort_option.dart:28-30`). That is a product rule, so it stays with
      // the app: pass `descending: true` to get the old behaviour.
      ItemSortField.openedAt => 'openedAt $direction',
    };
  }
}
