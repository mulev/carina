// Written TDD-first: nothing ports. fablum spells its table out as a literal
// (`database_helper.dart:43-67`), so there is no renderer to take — what
// carries over is the physical schema that literal describes, including the
// index per duplicate-detection column.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
  });

  tearDown(() => db.close());

  Future<String> createdSql(ItemSchema schema) async {
    await schema.create(db);
    final rows = await db.query(
      'sqlite_master',
      columns: ['sql'],
      where: 'name = ?',
      whereArgs: ['items'],
    );
    return rows.single['sql']! as String;
  }

  group('create', () {
    test('declares the seven contract columns in contract order', () async {
      expect(
        await createdSql(const ItemSchema()),
        contains(
          'id TEXT PRIMARY KEY, title TEXT NOT NULL, subtitle TEXT, '
          'cover TEXT, kind TEXT NOT NULL, addedAt INTEGER NOT NULL, '
          'openedAt INTEGER',
        ),
      );
    });

    test('renders an app column with its type, NOT NULL and DEFAULT', () async {
      final sql = await createdSql(
        ItemSchema(
          appColumns: [
            ItemColumn(
              'categorizationStatus',
              ItemColumnType.text,
              notNull: true,
              defaultValue: 'pending',
            ),
            ItemColumn(
              'categorizationRetries',
              ItemColumnType.integer,
              notNull: true,
              defaultValue: 0,
            ),
            ItemColumn('totalProgression', ItemColumnType.real),
            ItemColumn('thumbnail', ItemColumnType.blob),
          ],
        ),
      );

      expect(
        sql,
        contains("categorizationStatus TEXT NOT NULL DEFAULT 'pending'"),
      );
      expect(sql, contains('categorizationRetries INTEGER NOT NULL DEFAULT 0'));
      expect(sql, contains('totalProgression REAL'));
      expect(sql, contains('thumbnail BLOB'));
    });

    test('indexes the app columns that asked for it, and no others', () async {
      await createdSql(
        ItemSchema(
          appColumns: [
            ItemColumn('fileHash', ItemColumnType.text, indexed: true),
            ItemColumn('author', ItemColumnType.text),
          ],
        ),
      );

      final indexes = (await db.query(
        'sqlite_master',
        columns: ['name'],
        where: "type = 'index'",
      )).map((row) => row['name']).toList();

      expect(indexes, contains('idx_items_fileHash'));
      expect(indexes, isNot(contains('idx_items_author')));
    });

    test('executes, and the table holds exactly the declared set', () async {
      await createdSql(
        ItemSchema(appColumns: [ItemColumn('author', ItemColumnType.text)]),
      );

      final info = await db.rawQuery('PRAGMA table_info(items)');

      expect(info.map((row) => row['name']).toList(), [
        'id',
        'title',
        'subtitle',
        'cover',
        'kind',
        'addedAt',
        'openedAt',
        'author',
      ]);
    });
  });

  group('ItemColumn', () {
    test('rejects a name that collides with a contract column', () {
      for (final name in ItemSchema.contractColumns.keys) {
        expect(
          () => ItemColumn(name, ItemColumnType.text),
          throwsArgumentError,
          reason: name,
        );
      }
    });

    test('rejects a name that is not a SQL identifier', () {
      const illegal = [
        'foo); DROP TABLE items; --',
        'foo bar',
        '"foo"',
        'foo-bar',
        '1foo',
        '',
      ];

      for (final name in illegal) {
        expect(
          () => ItemColumn(name, ItemColumnType.text),
          throwsArgumentError,
          reason: name,
        );
      }
    });

    test('accepts a plain identifier', () {
      expect(ItemColumn('fileHash', ItemColumnType.text).name, 'fileHash');
    });
  });

  group('hasColumn', () {
    test('answers for contract and app columns, and only those', () {
      final schema = ItemSchema(
        appColumns: [ItemColumn('author', ItemColumnType.text)],
      );

      expect(schema.hasColumn('title'), isTrue);
      expect(schema.hasColumn('author'), isTrue);
      expect(schema.hasColumn('fileHash'), isFalse);
    });
  });
}
