// The worked non-reading example, end to end: a tutoring app whose resume
// token is `lesson:14#q3` — deliberately not valid JSON. fablum's repository
// would have parsed it and zeroed the progression on it
// (`book_progress_repository.dart:46-55`); that it round-trips untouched here
// is the executable proof that carina never reads the app's token, and the
// regression guard against anyone reintroducing a parse.
import 'package:carina/items.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/stored_item.dart';
import '../helpers/test_item.dart';

/// The tutoring app's course, as a fraction of its 24 lessons.
ItemProgress atLesson(int lesson) =>
    ItemProgress(fraction: lesson / 24, resumeToken: 'lesson:$lesson#q3');

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    CarinaLogger.enableTestMode();
  });
  tearDownAll(CarinaLogger.disableTestMode);

  test('a course resumes where the student left it', () async {
    final courses = SqfliteItemStore<StoredItem>(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
      schema: storedItemSchema(),
      codec: const StoredItemCodec(ItemKindRegistry([testItemKind])),
      migrations: [ItemProgressStore.migration],
    );
    addTearDown(courses.close);
    await courses.add(storedItem(id: 'algebra', title: 'Algebra I'));
    await courses.add(storedItem(id: 'geometry', title: 'Geometry'));

    var now = DateTime.utc(2026);
    final database = await courses.database;
    final progress = ItemProgressStore(
      database: database,
      coalescer: ItemWriteCoalescer(
        minWriteInterval: const Duration(minutes: 1),
        clock: () => now,
      ),
    );

    ItemProgress? reported;
    var probeCalls = 0;
    final tracker = ItemProgressTracker(
      itemId: 'algebra',
      store: progress,
      probe: () async {
        probeCalls++;
        return reported;
      },
    );
    addTearDown(tracker.dispose);

    // Nothing stored: the student opens the course for the first time.
    expect(await tracker.restore(), isNull);

    tracker.markRestored();
    reported = atLesson(6);
    await tracker.saveNow();

    expect(await progress.read('algebra'), atLesson(6));

    // A minute later, lesson 7 — a new position outside the window lands.
    now = now.add(const Duration(minutes: 1));
    reported = atLesson(7);
    await tracker.saveNow();

    expect(await progress.read('algebra'), atLesson(7));

    // The same position again: the sentinel survives, so the repeat never
    // reached SQLite.
    await database.update(
      'carina_item_progress',
      {'resumeToken': 'sentinel'},
      where: 'itemId = ?',
      whereArgs: ['algebra'],
    );
    await tracker.saveNow();

    expect((await progress.read('algebra'))!.resumeToken, 'sentinel');
    expect(probeCalls, 3);

    // Jumping to lesson 14: the tick during the jump reports where the
    // student is not, so it is dropped.
    tracker.isSuspended = true;
    reported = atLesson(14);
    await tracker.saveNow();

    expect((await progress.read('algebra'))!.resumeToken, 'sentinel');
    expect(probeCalls, 3);

    // Resumed, then the screen closes: forced, so it lands inside the window.
    tracker.isSuspended = false;
    await tracker.saveFinal();

    // Another course written inside the first's window still lands: one
    // item's cadence does not starve another's.
    expect(
      await progress.write(itemId: 'geometry', progress: atLesson(3)),
      isTrue,
    );

    // A fresh store over the same database, as after a process restart: the
    // coalescer's slot is gone and the token comes back byte-identical.
    final resumed = await ItemProgressStore(database: database).read('algebra');

    expect(resumed!.fraction, 14 / 24);
    expect(resumed.resumeToken, 'lesson:14#q3');
    expect(await progress.read('geometry'), atLesson(3));

    // Dropping the course drops its progress with it.
    await courses.remove('algebra');

    expect(await progress.read('algebra'), isNull);
    expect(await progress.read('geometry'), atLesson(3));
  });
}
