// The persistence half of fablum's
// `test/features/home/repository/book_progress_repository_test.dart`. The six
// decision-rule cases do not come across: Phase 15's
// `item_write_coalescer_test.dart` already owns them against an opaque values
// map, and this store delegates the decision to that rule. What is left is
// that the progress write routes through it, and the two rules the coalescer
// cannot see — the null clear and the record-after-write ordering.
//
// The donor's sentinel technique ports verbatim (`:128-135`): stamp the row
// between two calls, and a surviving sentinel proves the second call never
// reached SQLite.
import 'dart:io';

import 'package:carina/items.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/stored_item.dart';
import '../helpers/test_item.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    CarinaLogger.enableTestMode();
  });
  tearDownAll(CarinaLogger.disableTestMode);

  const codec = StoredItemCodec(ItemKindRegistry([testItemKind]));
  const window = Duration(minutes: 1);

  late SqfliteItemStore<StoredItem> items;
  late DatabaseExecutor database;
  late ItemProgressStore progress;
  late DateTime now;

  SqfliteItemStore<StoredItem> openItems({String? path}) => SqfliteItemStore(
    factory: databaseFactoryFfi,
    path: path ?? inMemoryDatabasePath,
    schema: storedItemSchema(),
    codec: codec,
    migrations: [ItemProgressStore.migration],
  );

  setUp(() async {
    now = DateTime.utc(2026);
    items = openItems();
    database = await items.database;
    await items.add(storedItem(id: 'a', title: 'Algebra I'));
    await items.add(storedItem(id: 'b', title: 'Geometry'));
    progress = ItemProgressStore(
      database: database,
      coalescer: ItemWriteCoalescer(minWriteInterval: window, clock: () => now),
    );
  });

  tearDown(() => items.close());

  Future<void> stampSentinel(String itemId) => database.update(
    'carina_item_progress',
    {'resumeToken': 'sentinel'},
    where: 'itemId = ?',
    whereArgs: [itemId],
  );

  test('the migration builds the table at version 2', () async {
    expect(await (await items.database).getVersion(), 2);
    expect(await progress.read('a'), isNull);
  });

  test('a repeat of the stored position never reaches SQLite', () async {
    final position = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');
    expect(await progress.write(itemId: 'a', progress: position), isTrue);
    await stampSentinel('a');

    expect(await progress.write(itemId: 'a', progress: position), isFalse);
    expect((await progress.read('a'))!.resumeToken, 'sentinel');
  });

  test('a new position inside the window is dropped', () async {
    await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1'),
    );

    final landed = await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.5, resumeToken: 'lesson:12#q4'),
    );

    expect(landed, isFalse);
    expect((await progress.read('a'))!.fraction, 0.25);
  });

  test('a forced write lands inside the window', () async {
    await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1'),
    );

    final landed = await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.5, resumeToken: 'lesson:12#q4'),
      force: true,
    );

    expect(landed, isTrue);
    expect((await progress.read('a'))!.fraction, 0.5);
  });

  test('a null progress clears the row inside the window', () async {
    await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1'),
    );

    final landed = await progress.write(itemId: 'a', progress: null);

    expect(landed, isTrue);
    expect(await progress.read('a'), isNull);
  });

  test('read returns the stored fraction and token', () async {
    await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1'),
    );

    expect(
      await progress.read('a'),
      ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1'),
    );
  });

  test('read of an unknown id is null', () async {
    expect(await progress.read('nobody'), isNull);
  });

  test('a position with no token round-trips as no token', () async {
    await progress.write(itemId: 'a', progress: ItemProgress(fraction: 0.25));

    expect((await progress.read('a'))!.resumeToken, isNull);
  });

  test('readAll returns one entry per stored id', () async {
    await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1'),
    );
    await progress.write(
      itemId: 'b',
      progress: ItemProgress(fraction: 0.5, resumeToken: 'lesson:12#q4'),
    );

    final all = await progress.readAll(['a', 'b', 'nobody']);

    expect(all.keys, unorderedEquals(['a', 'b']));
    expect(all['a']!.resumeToken, 'lesson:6#q1');
    expect(all['b']!.fraction, 0.5);
  });

  test('readAll of no ids queries nothing', () async {
    expect(await progress.readAll(const []), isEmpty);
  });

  test('deleting the item takes its progress with it', () async {
    await progress.write(
      itemId: 'a',
      progress: ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1'),
    );

    await items.remove('a');

    expect(await progress.read('a'), isNull);
  });

  test('a write that throws leaves the coalescer free to retry', () async {
    final coalescer = ItemWriteCoalescer(minWriteInterval: Duration.zero);
    // Its own file: sqflite hands out one instance per path, so a second
    // in-memory store would be the live one this case closes.
    final dir = await Directory.systemTemp.createTemp('carina_progress_');
    addTearDown(() => dir.delete(recursive: true));
    final doomed = openItems(path: p.join(dir.path, 'items.db'));
    final closedDatabase = await doomed.database;
    await doomed.close();
    final position = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');

    await expectLater(
      ItemProgressStore(
        database: closedDatabase,
        coalescer: coalescer,
      ).write(itemId: 'a', progress: position),
      throwsA(isA<Object>()),
    );

    final retry = ItemProgressStore(database: database, coalescer: coalescer);
    expect(await retry.write(itemId: 'a', progress: position), isTrue);
    expect((await progress.read('a'))!.fraction, 0.25);
  });
}
