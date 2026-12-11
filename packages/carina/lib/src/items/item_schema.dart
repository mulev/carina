import 'package:sqflite_common/sqlite_api.dart';

/// The storage class SQLite keeps an [ItemColumn] in.
enum ItemColumnType {
  /// Stored as `TEXT`.
  text,

  /// Stored as `INTEGER`.
  integer,

  /// Stored as `REAL`.
  real,

  /// Stored as `BLOB`.
  blob;

  /// The SQL keyword this type is declared with.
  String get sql => name.toUpperCase();
}

/// One app-declared column on carina's `items` table.
///
/// Carina never names one. It renders the declaration, validates the
/// identifier, and otherwise treats the value as opaque.
class ItemColumn {
  /// Declares a column, rejecting a name that is not a bare SQL identifier or
  /// that collides with one of carina's own.
  ///
  /// The identifier check is a trust boundary: this name reaches SQL by
  /// concatenation, because SQLite takes no parameter in a column position.
  ItemColumn(
    this.name,
    this.type, {
    this.notNull = false,
    this.defaultValue,
    this.indexed = false,
  }) {
    if (!_identifier.hasMatch(name)) {
      throw ArgumentError.value(name, 'name', 'Not a SQL identifier');
    }
    if (ItemSchema.contractColumns.containsKey(name)) {
      throw ArgumentError.value(name, 'name', 'Collides with a carina column');
    }
  }

  static final _identifier = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

  /// The column name, as the app declared it.
  final String name;

  /// How SQLite stores the value.
  final ItemColumnType type;

  /// Whether the column is declared `NOT NULL`.
  final bool notNull;

  /// The `DEFAULT` to declare, or null for none.
  ///
  /// A default is how the donor added columns to a populated table without a
  /// rewrite (`database_helper.dart:78-84`), so it is part of the declaration
  /// rather than something the app backfills afterwards.
  final Object? defaultValue;

  /// Whether to create an index over this column.
  final bool indexed;
}

/// The `items` table: carina's seven contract columns plus the app's own.
class ItemSchema {
  /// Declares the table, with [appColumns] appended to carina's own.
  const ItemSchema({this.appColumns = const []});

  /// Column name to SQL declaration. Mirrors `CarinaItem`'s field set — the
  /// contract is the schema, so a field added there is a migration here.
  static const Map<String, String> contractColumns = {
    'id': 'TEXT PRIMARY KEY',
    'title': 'TEXT NOT NULL',
    'subtitle': 'TEXT',
    'cover': 'TEXT',
    'kind': 'TEXT NOT NULL',
    'addedAt': 'INTEGER NOT NULL',
    'openedAt': 'INTEGER',
  };

  /// The columns the app adds to carina's table.
  final List<ItemColumn> appColumns;

  /// Whether [name] is a column on this table, carina's or the app's.
  bool hasColumn(String name) =>
      contractColumns.containsKey(name) ||
      appColumns.any((column) => column.name == name);

  /// Carina's schema version 1: the table and the app's indexes.
  Future<void> create(DatabaseExecutor db) async {
    final declarations = [
      for (final entry in contractColumns.entries)
        '${entry.key} ${entry.value}',
      for (final column in appColumns) _declare(column),
    ];
    await db.execute('CREATE TABLE items (${declarations.join(', ')})');
    for (final column in appColumns.where((column) => column.indexed)) {
      await db.execute(
        'CREATE INDEX idx_items_${column.name} ON items(${column.name})',
      );
    }
  }

  String _declare(ItemColumn column) {
    final declaration = StringBuffer('${column.name} ${column.type.sql}');
    if (column.notNull) {
      declaration.write(' NOT NULL');
    }
    final value = column.defaultValue;
    if (value != null) {
      declaration.write(' DEFAULT ${_literal(value)}');
    }
    return declaration.toString();
  }

  String _literal(Object value) =>
      value is String ? "'${value.replaceAll("'", "''")}'" : '$value';
}
