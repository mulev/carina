// A partial port of fablum's `test/core/data/book_repository_test.dart` (1711
// lines), declared honestly: the generalisable half, with the vocabulary
// renamed. The relevance tiers and the LIKE escaping come across case for case
// (`book_repository.dart:85-125`) because getting either subtly wrong is how a
// search silently stops matching. The genre-filter, categorization-queue and
// language groups do not come across — they assert app-owned concerns and stay
// in fablum.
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
  late SqfliteItemStore<StoredItem> store;

  SqfliteItemStore<StoredItem> openStore({
    String? path,
    ItemWriteCoalescer? coalescer,
  }) => SqfliteItemStore(
    factory: databaseFactoryFfi,
    path: path ?? inMemoryDatabasePath,
    schema: storedItemSchema(),
    codec: codec,
    coalescer: coalescer,
  );

  setUp(() => store = openStore());
  tearDown(() => store.close());

  group('add and byId', () {
    test('round-trips every contract column and every app column', () async {
      final item = storedItem(
        id: 'a',
        title: 'Dune',
        subtitle: 'Frank Herbert',
        cover: const CoverSource.file('/covers/dune.jpg'),
        addedAt: DateTime.utc(2026, 3, 4),
        openedAt: DateTime.utc(2026, 5, 6),
        author: 'Frank Herbert',
        fileHash: 'abc123',
      );

      await store.add(item);

      expect(await store.byId('a'), item);
    });

    test('round-trips an item whose optional fields are all null', () async {
      final item = storedItem(id: 'b');

      await store.add(item);

      final read = await store.byId('b');
      expect(read, item);
      expect(read!.subtitle, isNull);
      expect(read.cover, isNull);
      expect(read.openedAt, isNull);
      expect(read.author, isNull);
    });

    test('returns null for an id the table does not hold', () async {
      expect(await store.byId('missing'), isNull);
    });
  });

  group('all', () {
    setUp(() async {
      await store.add(
        storedItem(
          id: 'a',
          title: 'beta',
          addedAt: DateTime.utc(2026, 1, 1),
          author: 'Zoe',
        ),
      );
      await store.add(
        storedItem(
          id: 'b',
          title: 'Alpha',
          addedAt: DateTime.utc(2026, 2, 2),
          author: 'Amos',
        ),
      );
      await store.add(
        storedItem(
          id: 'c',
          title: 'gamma',
          addedAt: DateTime.utc(2026, 3, 3),
          author: 'Mira',
        ),
      );
    });

    Future<List<String>> ids({
      ItemSort? sort,
      String? where,
      List<Object?>? whereArgs,
    }) async => (await store.all(
      sort: sort ?? const ItemSort(ItemSortField.addedAt, descending: true),
      where: where,
      whereArgs: whereArgs,
    )).map((item) => item.id).toList();

    test('orders by recency by default', () async {
      expect(await ids(), ['c', 'b', 'a']);
    });

    test('orders by title, case-insensitively', () async {
      expect(await ids(sort: const ItemSort(ItemSortField.title)), [
        'b',
        'a',
        'c',
      ]);
    });

    test('orders by an app column', () async {
      expect(await ids(sort: const ItemSort.column('author')), ['b', 'c', 'a']);
    });

    test('filters on the app predicate without reading it', () async {
      expect(await ids(where: 'author LIKE ?', whereArgs: ['%o%']), ['b', 'a']);
    });
  });

  group('search', () {
    setUp(() async {
      await store.add(storedItem(id: 'exact', title: 'Dune'));
      await store.add(storedItem(id: 'prefix', title: 'Dune Messiah'));
      await store.add(
        storedItem(id: 'contains', title: 'The Dune Encyclopedia'),
      );
      await store.add(
        storedItem(
          id: 'subtitle',
          title: 'Children of Caladan',
          subtitle: 'a dune companion',
        ),
      );
      await store.add(storedItem(id: 'unrelated', title: 'Neuromancer'));
    });

    test(
      'orders exact title, then prefix, then contains, then subtitle',
      () async {
        final hits = await store.search('dune');

        expect(hits.map((item) => item.id).toList(), [
          'exact',
          'prefix',
          'contains',
          'subtitle',
        ]);
      },
    );

    test('is case-insensitive', () async {
      expect((await store.search('DUNE')).first.id, 'exact');
    });

    test('escapes the LIKE wildcards in the query', () async {
      await store.add(storedItem(id: 'percent', title: '100% cotton'));
      await store.add(storedItem(id: 'decoy', title: '100 percent cotton'));

      final hits = await store.search('100%');

      expect(hits.map((item) => item.id).toList(), ['percent']);
    });

    test('escapes an underscore in the query', () async {
      await store.add(storedItem(id: 'underscore', title: 'file_name'));
      await store.add(storedItem(id: 'decoy', title: 'filename'));

      expect(
        (await store.search('file_name')).map((item) => item.id).toList(),
        ['underscore'],
      );
    });

    test('takes the app predicate alongside the query', () async {
      final hits = await store.search(
        'dune',
        where: 'id = ?',
        whereArgs: ['prefix'],
      );

      expect(hits.map((item) => item.id).toList(), ['prefix']);
    });
  });

  group('update', () {
    test(
      'returns true on a landed write and false on a coalesced one',
      () async {
        await store.add(storedItem(id: 'a', author: 'first'));

        expect(await store.update('a', {'author': 'second'}), isTrue);
        expect(await store.update('a', {'author': 'third'}), isFalse);

        expect((await store.byId('a'))!.author, 'second');
      },
    );

    test('writes a forced call inside the window', () async {
      await store.add(storedItem(id: 'a'));
      await store.update('a', {'author': 'second'});

      expect(await store.update('a', {'author': 'third'}, force: true), isTrue);
      expect((await store.byId('a'))!.author, 'third');
    });

    test('writes every call when the app widens the window to zero', () async {
      store = openStore(
        coalescer: ItemWriteCoalescer(minWriteInterval: Duration.zero),
      );
      await store.add(storedItem(id: 'a'));

      expect(await store.update('a', {'author': 'second'}), isTrue);
      expect(await store.update('a', {'author': 'third'}), isTrue);
      expect((await store.byId('a'))!.author, 'third');
    });
  });

  group('remove and count', () {
    setUp(() async {
      await store.add(storedItem(id: 'a', author: 'Amos'));
      await store.add(storedItem(id: 'b', author: 'Zoe'));
    });

    test('remove deletes one row and leaves the rest intact', () async {
      await store.remove('a');

      expect(await store.byId('a'), isNull);
      expect(await store.byId('b'), isNotNull);
    });

    test('count returns the table count, or the filtered count', () async {
      expect(await store.count(), 2);
      expect(await store.count(where: 'author = ?', whereArgs: ['Zoe']), 1);
      expect(await store.count(where: 'author IS NULL'), 0);
    });
  });

  group('database', () {
    test('opens lazily and hands out one instance', () async {
      final dir = await Directory.systemTemp.createTemp('carina_store_');
      addTearDown(() => dir.delete(recursive: true));
      final path = p.join(dir.path, 'items.db');
      final lazy = openStore(path: path);
      addTearDown(lazy.close);

      expect(File(path).existsSync(), isFalse);

      final opened = await lazy.database;

      expect(File(path).existsSync(), isTrue);
      expect(await lazy.database, same(opened));
    });

    test('reopens after close rather than throwing', () async {
      await store.add(storedItem(id: 'a'));
      await store.close();

      expect(await store.count(), 0);
    });
  });
}
