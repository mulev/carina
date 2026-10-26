// Two things nothing else proves: that `ItemRowCodec` round-trips an item
// through a plain row, and that `CarinaItemStore` is implementable without
// SQLite — an app may back it with anything, which is the point of declaring
// the contract separately from the sqflite implementation.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/stored_item.dart';
import '../helpers/test_item.dart';

/// A [CarinaItemStore] over a map, built to the contract and nothing else.
class MapItemStore implements CarinaItemStore<StoredItem> {
  MapItemStore(this.codec);

  /// Round-trips each item through a row, so the fake stores what a database
  /// would store rather than the object it was handed.
  final ItemRowCodec<StoredItem> codec;

  final _rows = <String, Map<String, Object?>>{};

  @override
  Future<void> add(StoredItem item) async => _rows[item.id] = codec.toRow(item);

  @override
  Future<StoredItem?> byId(String id) async {
    final row = _rows[id];
    return row == null ? null : codec.fromRow(row);
  }

  @override
  Future<List<StoredItem>> all({
    ItemSort sort = const ItemSort(ItemSortField.addedAt, descending: true),
    String? where,
    List<Object?>? whereArgs,
  }) async => _rows.values.map(codec.fromRow).toList();

  @override
  Future<List<StoredItem>> search(
    String query, {
    ItemSort sort = const ItemSort(ItemSortField.addedAt, descending: true),
    String? where,
    List<Object?>? whereArgs,
  }) async => (await all()).where((item) {
    final needle = query.toLowerCase();
    return item.title.toLowerCase().contains(needle) ||
        (item.subtitle?.toLowerCase().contains(needle) ?? false);
  }).toList();

  @override
  Future<int> count({String? where, List<Object?>? whereArgs}) async =>
      _rows.length;

  @override
  Future<bool> update(
    String id,
    Map<String, Object?> values, {
    bool force = false,
  }) async {
    final row = _rows[id];
    if (row == null) return false;
    row.addAll(values);
    return true;
  }

  @override
  Future<void> remove(String id) async => _rows.remove(id);

  @override
  Future<void> close() async => _rows.clear();
}

void main() {
  const codec = StoredItemCodec(ItemKindRegistry([testItemKind]));

  group('ItemRowCodec round-trip', () {
    test('preserves every contract field and every app field', () {
      final item = storedItem(
        id: 'a',
        title: 'Dune',
        subtitle: 'Frank Herbert',
        cover: const CoverSource.network('https://example.test/dune.jpg'),
        addedAt: DateTime.utc(2026, 3, 4, 5, 6, 7),
        openedAt: DateTime.utc(2026, 8, 9, 10, 11, 12),
        author: 'Frank Herbert',
        fileHash: 'abc123',
      );

      final read = codec.fromRow(codec.toRow(item));

      expect(read.id, item.id);
      expect(read.title, item.title);
      expect(read.subtitle, item.subtitle);
      expect(read.cover, isA<NetworkCover>());
      expect(
        (read.cover! as NetworkCover).url,
        'https://example.test/dune.jpg',
      );
      expect(read.kind.id, item.kind.id);
      expect(read.addedAt, item.addedAt);
      expect(read.openedAt, item.openedAt);
      expect(read.author, item.author);
      expect(read.fileHash, item.fileHash);
      expect(read, item);
    });

    test('preserves a null subtitle, cover and openedAt', () {
      final item = storedItem(id: 'b');

      final read = codec.fromRow(codec.toRow(item));

      expect(read.subtitle, isNull);
      expect(read.cover, isNull);
      expect(read.openedAt, isNull);
      expect(read, item);
    });

    test('preserves each cover variant', () {
      for (final cover in const [
        CoverSource.file('/covers/a.jpg'),
        CoverSource.asset('assets/a.jpg'),
        CoverSource.network('https://example.test/a.jpg'),
        CoverSource.generated(),
      ]) {
        final item = storedItem(id: 'c', cover: cover);

        expect(codec.fromRow(codec.toRow(item)), item, reason: '$cover');
      }
    });

    test('ignores a column the query added', () {
      final row = codec.toRow(storedItem(id: 'd'))..['relevance'] = 1;

      expect(codec.fromRow(row).id, 'd');
    });
  });

  group('CarinaItemStore implemented over a map', () {
    test('stores, reads back and removes an item', () async {
      final store = MapItemStore(codec);
      final item = storedItem(id: 'a', author: 'Amos');

      await store.add(item);
      expect(await store.byId('a'), item);
      expect(await store.count(), 1);

      expect(await store.update('a', {'author': 'Zoe'}), isTrue);
      expect((await store.byId('a'))!.author, 'Zoe');

      await store.remove('a');
      expect(await store.byId('a'), isNull);
    });

    test('searches title and subtitle', () async {
      final store = MapItemStore(codec);
      await store.add(storedItem(id: 'a', title: 'Dune'));
      await store.add(storedItem(id: 'b', subtitle: 'a dune companion'));
      await store.add(storedItem(id: 'c', title: 'Neuromancer'));

      final hits = await store.search('dune');

      expect(hits.map((item) => item.id).toSet(), {'a', 'b'});
    });
  });
}
