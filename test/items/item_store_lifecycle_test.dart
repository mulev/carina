// The whole stack against a real file: create at version 1, write through the
// coalescer, close, reopen the same file with one more migration, and read the
// rows back. Every unit suite beside this one runs in memory, where a schema
// upgrade over existing rows cannot happen — and that upgrade is the path the
// donor broke (`database_helper.dart:118-124`).
import 'dart:io';

import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/stored_item.dart';
import '../helpers/test_item.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  const codec = StoredItemCodec(ItemKindRegistry([testItemKind]));
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('carina_item_store_');
  });

  tearDown(() => directory.delete(recursive: true));

  test('survives a close, a reopen and an added column', () async {
    final path = p.join(directory.path, 'items.db');
    final store = SqfliteItemStore<StoredItem>(
      factory: databaseFactoryFfi,
      path: path,
      schema: storedItemSchema(),
      codec: codec,
    );

    await store.add(
      storedItem(
        id: 'a',
        title: 'Dune',
        addedAt: DateTime.utc(2026, 1, 1),
        author: 'Herbert',
      ),
    );
    await store.add(
      storedItem(
        id: 'b',
        title: 'Dune Messiah',
        addedAt: DateTime.utc(2026, 2, 2),
        author: 'Herbert',
      ),
    );
    await store.add(
      storedItem(
        id: 'c',
        title: 'Children of Dune',
        addedAt: DateTime.utc(2026, 3, 3),
        author: 'Herbert',
      ),
    );

    expect(await store.update('a', {'author': 'Frank Herbert'}), isTrue);
    expect(await store.update('a', {'author': 'F. Herbert'}), isFalse);
    expect((await store.byId('a'))!.author, 'Frank Herbert');
    expect(await (await store.database).getVersion(), 1);

    await store.close();

    final upgraded = SqfliteItemStore<StoredItem>(
      factory: databaseFactoryFfi,
      path: path,
      schema: storedItemSchema(),
      codec: codec,
      migrations: [
        ItemMigration(
          2,
          (db) => db.execute('ALTER TABLE items ADD COLUMN language TEXT'),
        ),
      ],
    );

    expect(await upgraded.count(), 3);
    expect(await (await upgraded.database).getVersion(), 2);

    final survivors = await upgraded.all(
      sort: const ItemSort(ItemSortField.title),
    );
    expect(survivors.map((item) => item.id).toList(), ['c', 'a', 'b']);
    expect((await upgraded.byId('a'))!.author, 'Frank Herbert');

    // The column carina never heard of, read on the connection it opened.
    final rows = await (await upgraded.database).query(
      'items',
      columns: ['id', 'language'],
    );
    expect(rows.map((row) => row['language']).toList(), [null, null, null]);

    expect((await upgraded.search('dune')).length, 3);

    await upgraded.close();
    expect(File(path).existsSync(), isTrue);
  });
}
