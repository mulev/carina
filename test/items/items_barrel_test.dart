// Imports the facet barrel and nothing from `lib/src`, so an export this
// phase forgets fails here rather than in the first app that tries.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/stored_item.dart';
import '../helpers/test_item.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('the barrel exports everything a store needs', () async {
    const codec = StoredItemCodec(ItemKindRegistry([testItemKind]));
    final schema = ItemSchema(
      appColumns: [
        ItemColumn('author', ItemColumnType.text),
        ItemColumn('fileHash', ItemColumnType.text, indexed: true),
      ],
    );
    final store = SqfliteItemStore<StoredItem>(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
      schema: schema,
      codec: codec,
      coalescer: ItemWriteCoalescer(minWriteInterval: Duration.zero),
      migrations: [
        ItemMigration(2, (db) => db.execute('CREATE TABLE notes (id TEXT)')),
      ],
    );
    addTearDown(store.close);

    expect(store, isA<CarinaItemStore<StoredItem>>());

    await store.add(storedItem(id: 'a', title: 'Dune', author: 'Herbert'));

    expect(
      (await store.all(sort: const ItemSort(ItemSortField.title))).single.id,
      'a',
    );
    expect(
      (await store.all(sort: const ItemSort.column('author'))).single.author,
      'Herbert',
    );
    expect((await store.search('dune')).single.id, 'a');
    expect(await store.count(), 1);
    expect(await (await store.database).getVersion(), 2);
  });
}
