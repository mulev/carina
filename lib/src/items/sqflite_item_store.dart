import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common/utils/utils.dart' show firstIntValue;

import 'carina_item.dart';
import 'item_migration_runner.dart';
import 'item_schema.dart';
import 'item_sort.dart';
import 'item_store.dart';
import 'item_write_coalescer.dart';

/// The ordering a collection reads in when its caller asks for none.
const _defaultSort = ItemSort(ItemSortField.addedAt, descending: true);

/// Implements the item store over a sqflite database.
///
/// Opens lazily through the injected [DatabaseFactory], never through
/// sqflite's global `databaseFactory`: an app on mobile passes the plugin's
/// factory, a desktop app or a test passes an FFI one, and carina itself
/// depends on neither.
class SqfliteItemStore<T extends CarinaItem> implements CarinaItemStore<T> {
  /// Takes everything it needs from the caller: where the file lives, what the
  /// table looks like, how a row becomes an item, and which steps build it.
  ///
  /// Carina's baseline is prepended to [migrations], so an app's own first
  /// migration is version 2.
  SqfliteItemStore({
    required DatabaseFactory factory,
    required String path,
    required ItemSchema schema,
    required ItemRowCodec<T> codec,
    List<ItemMigration> migrations = const [],
    ItemWriteCoalescer? coalescer,
  }) : _factory = factory,
       _path = path,
       _schema = schema,
       _codec = codec,
       _coalescer = coalescer ?? ItemWriteCoalescer(),
       _runner = ItemMigrationRunner([
         ItemMigration(1, schema.create),
         ...migrations,
       ]);

  final DatabaseFactory _factory;
  final String _path;
  final ItemSchema _schema;
  final ItemRowCodec<T> _codec;
  final ItemWriteCoalescer _coalescer;
  final ItemMigrationRunner _runner;

  Database? _database;

  /// The open database, for carina facets that contribute their own tables
  /// through `migrations` and must read them on the same connection — Phase
  /// 20's progress table and its `itemId REFERENCES items(id)` foreign key are
  /// the first case. It is a `Future` because the open is lazy: the file is
  /// not touched, and the chain not replayed, until something asks.
  ///
  /// Not a general escape hatch. Carina's own facets use it; an app reaching
  /// for it is writing SQL carina will not migrate for it.
  Future<Database> get database async =>
      _database ??= await _factory.openDatabase(
        _path,
        options: OpenDatabaseOptions(
          version: _runner.targetVersion,
          // Kept from `database_helper.dart:28-30`: an app that adds a child
          // table through its own migration gets referential integrity
          // without asking for it.
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: _runner.onCreate,
          onUpgrade: _runner.onUpgrade,
        ),
      );

  @override
  Future<List<T>> all({
    ItemSort sort = _defaultSort,
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    final rows = await db.query(
      'items',
      where: where,
      whereArgs: whereArgs,
      orderBy: sort.sqlOrderBy(_schema),
    );
    return rows.map(_codec.fromRow).toList();
  }

  @override
  Future<List<T>> search(
    String query, {
    ItemSort sort = _defaultSort,
    String? where,
    List<Object?>? whereArgs,
  }) async {
    // Escaped backslash first, or the escapes themselves get escaped. Ported
    // from `book_repository.dart:85-89`.
    final needle = query
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_')
        .toLowerCase();
    final contains = '%$needle%';
    final startsWith = '$needle%';

    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT *,
        CASE
          WHEN LOWER(title) = ? THEN 1
          WHEN LOWER(title) LIKE ? ESCAPE '\\' THEN 2
          WHEN LOWER(title) LIKE ? ESCAPE '\\' THEN 3
          WHEN LOWER(COALESCE(subtitle, '')) LIKE ? ESCAPE '\\' THEN 4
          ELSE 5
        END AS relevance
      FROM items
      WHERE (LOWER(title) LIKE ? ESCAPE '\\'
         OR LOWER(COALESCE(subtitle, '')) LIKE ? ESCAPE '\\')
      ${where == null ? '' : 'AND ($where)'}
      ORDER BY relevance ASC, ${sort.sqlOrderBy(_schema)}
    ''',
      [
        needle,
        startsWith,
        contains,
        contains,
        contains,
        contains,
        ...?whereArgs,
      ],
    );
    return rows.map(_codec.fromRow).toList();
  }

  @override
  Future<T?> byId(String id) async {
    final db = await database;
    final rows = await db.query(
      'items',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _codec.fromRow(rows.first);
  }

  @override
  Future<int> count({String? where, List<Object?>? whereArgs}) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM items${where == null ? '' : ' WHERE $where'}',
      whereArgs,
    );
    return firstIntValue(rows) ?? 0;
  }

  @override
  Future<void> add(T item) async {
    final db = await database;
    await db.insert('items', _codec.toRow(item));
  }

  @override
  Future<bool> update(
    String id,
    Map<String, Object?> values, {
    bool force = false,
  }) async {
    if (!_coalescer.shouldWrite(id, values, force: force)) return false;
    final db = await database;
    await db.update('items', values, where: 'id = ?', whereArgs: [id]);
    _coalescer.recordWrite(id, values);
    return true;
  }

  @override
  Future<void> remove(String id) async {
    final db = await database;
    await db.delete('items', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
