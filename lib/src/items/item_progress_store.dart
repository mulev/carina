import 'package:sqflite_common/sqlite_api.dart';

import 'item_migration_runner.dart';
import 'item_progress.dart';
import 'item_write_coalescer.dart';

/// The table this store owns, keyed by item id.
const _table = 'carina_item_progress';

/// Persists one progress row per item.
///
/// The executor is a constructor argument rather than a singleton reached for
/// inside: it must be the connection the item store opened, because the
/// foreign key and the migration that builds this table live there.
class ItemProgressStore {
  /// Writes through [database], deciding what to drop with [coalescer].
  ItemProgressStore({
    required DatabaseExecutor database,
    ItemWriteCoalescer? coalescer,
  }) : _database = database,
       _coalescer = coalescer ?? ItemWriteCoalescer();

  /// The schema step this store needs, for the app's
  /// `SqfliteItemStore(migrations: [ItemProgressStore.migration])`.
  ///
  /// Version 2: the item store prepends its own baseline table as version 1,
  /// and the runner requires a contiguous chain. An app that never passes it
  /// gets no table, no write path and no migration step.
  static final ItemMigration migration = ItemMigration(
    2,
    (db) => db.execute('''
    CREATE TABLE $_table (
      itemId      TEXT PRIMARY KEY REFERENCES items(id) ON DELETE CASCADE,
      fraction    REAL NOT NULL DEFAULT 0.0,
      resumeToken TEXT
    )
  '''),
  );

  final DatabaseExecutor _database;
  final ItemWriteCoalescer _coalescer;

  /// Persists [progress] for [itemId]. Returns true when the row was written,
  /// false when the coalescer judged this call redundant or premature.
  ///
  /// Pass [force] at a moment whose position has to survive the app dying —
  /// pause, close, screen dispose. A forced call always writes.
  ///
  /// A null [progress] clears the row and is never coalesced: losing a clear
  /// would leave behind the position the user just reset.
  Future<bool> write({
    required String itemId,
    required ItemProgress? progress,
    bool force = false,
  }) async {
    final values = <String, Object?>{
      'fraction': progress?.fraction,
      'resumeToken': progress?.resumeToken,
    };
    if (!_coalescer.shouldWrite(
      itemId,
      values,
      force: force || progress == null,
    )) {
      return false;
    }

    if (progress == null) {
      await _database.delete(_table, where: 'itemId = ?', whereArgs: [itemId]);
    } else {
      await _database.insert(_table, {
        'itemId': itemId,
        ...values,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // Recorded after the write, so a thrown statement leaves the next call
    // free — the donor's ordering (`book_progress_repository.dart:79-82`).
    _coalescer.recordWrite(itemId, values);
    return true;
  }

  /// The position stored for [itemId], or null when there is none.
  Future<ItemProgress?> read(String itemId) async {
    final rows = await _database.query(
      _table,
      where: 'itemId = ?',
      whereArgs: [itemId],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  /// The positions stored for [itemIds], keyed by item id, omitting the ids
  /// with no row.
  ///
  /// One query for a whole grid: a progress table keyed separately from the
  /// item row turns a card strip into an N+1 read without this.
  Future<Map<String, ItemProgress>> readAll(Iterable<String> itemIds) async {
    final ids = itemIds.toList();
    if (ids.isEmpty) return const {};
    final rows = await _database.query(
      _table,
      where: 'itemId IN (${List.filled(ids.length, '?').join(', ')})',
      whereArgs: ids,
    );
    return {for (final row in rows) row['itemId']! as String: _fromRow(row)};
  }

  ItemProgress _fromRow(Map<String, Object?> row) => ItemProgress(
    fraction: (row['fraction']! as num).toDouble(),
    resumeToken: row['resumeToken'] as String?,
  );
}
