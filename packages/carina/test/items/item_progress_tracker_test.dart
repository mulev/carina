// The assertions of fablum's `reader_progress_controller_test.dart` (493
// lines), reproduced against a probe closure. The donor file itself cannot be
// ported: it builds a `FakeFlureadiumPlatform`, swaps
// `FlureadiumPlatform.instance` and asserts through a `TestProgressConverter`
// (`:9-76`) — three flureadium types carina must not name. Each case below
// names the donor case it stands in for.
//
// The store under test is a real `ItemProgressStore` over a recording
// executor rather than an in-memory database: `fake_async` drives the cadence,
// and it cannot advance the real I/O an FFI database runs on.
import 'package:carina/items.dart';
import 'package:carina/utils.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  const interval = Duration(seconds: 5);
  const window = Duration(minutes: 1);

  late _RecordingExecutor executor;
  late DateTime now;
  late int probeCalls;
  ItemProgress? reported;
  Object? probeFailure;

  setUp(() {
    executor = _RecordingExecutor();
    now = DateTime.utc(2026);
    probeCalls = 0;
    reported = null;
    probeFailure = null;
  });

  ItemProgressTracker trackerWith({Duration coalescingWindow = window}) =>
      ItemProgressTracker(
        itemId: 'course-1',
        store: ItemProgressStore(
          database: executor,
          coalescer: ItemWriteCoalescer(
            minWriteInterval: coalescingWindow,
            clock: () => now,
          ),
        ),
        probe: () async {
          probeCalls++;
          final failure = probeFailure;
          if (failure != null) throw failure;
          return reported;
        },
        saveInterval: interval,
      );

  ItemProgress? storedProgress() {
    final row = executor.rows['course-1'];
    return row == null
        ? null
        : ItemProgress(
            fraction: row['fraction']! as double,
            resumeToken: row['resumeToken'] as String?,
          );
  }

  group('restore', () {
    test('hands back what the store holds', () async {
      final tracker = trackerWith();
      reported = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');
      tracker.markRestored();
      await tracker.saveNow();

      expect(await trackerWith().restore(), reported);
    });

    test('is null when nothing was ever saved', () async {
      expect(await trackerWith().restore(), isNull);
    });
  });

  group('the cadence', () {
    // Donor: "does not save when position has not been restored" (:123-134).
    test('saves nothing before the position is restored', () async {
      final tracker = trackerWith();
      reported = ItemProgress(fraction: 0.1);

      await tracker.saveNow();

      expect(executor.inserts, 0);
      expect(probeCalls, 0);
      expect(tracker.hasRestored, isFalse);
    });

    // Donor's `isNavigating` case.
    test('saves nothing while suspended', () async {
      final tracker = trackerWith()
        ..markRestored()
        ..isSuspended = true;
      reported = ItemProgress(fraction: 0.1);

      await tracker.saveNow();

      expect(executor.inserts, 0);
      expect(probeCalls, 0);
    });

    test('saves again once the suspension is lifted', () async {
      final tracker = trackerWith()
        ..markRestored()
        ..isSuspended = true;
      reported = ItemProgress(fraction: 0.1);
      await tracker.saveNow();

      tracker.isSuspended = false;
      await tracker.saveNow();

      expect(executor.inserts, 1);
    });

    test('writes nothing when the probe reports no position', () async {
      final tracker = trackerWith()..markRestored();

      await tracker.saveNow();

      expect(probeCalls, 1);
      expect(executor.inserts, 0);
    });

    // Donor's `positionsEqual` short-circuit. The window is zero here, so a
    // dropped write can only be the tracker's own comparison.
    test('never re-saves the position it last saved', () async {
      final tracker = trackerWith(coalescingWindow: Duration.zero)
        ..markRestored();
      reported = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');
      await tracker.saveNow();

      await tracker.saveNow();

      expect(probeCalls, 2);
      expect(executor.inserts, 1);
    });

    // Donor: "the periodic save is a cadence, not a last chance: unforced"
    // (:202-207).
    test('writes unforced, so the coalescer may drop a tick', () async {
      final tracker = trackerWith()..markRestored();
      reported = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');
      await tracker.saveNow();

      reported = ItemProgress(fraction: 7 / 24, resumeToken: 'lesson:7#q2');
      await tracker.saveNow();

      expect(executor.inserts, 1);
      expect(storedProgress()!.resumeToken, 'lesson:6#q1');
    });

    test('fires on the save interval', () {
      fakeAsync((async) {
        trackerWith().markRestored();
        reported = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');

        async.elapse(interval);

        expect(executor.inserts, 1);

        reported = ItemProgress(fraction: 0.5, resumeToken: 'lesson:12#q4');
        now = now.add(window);
        async.elapse(interval);

        expect(executor.inserts, 2);
      });
    });

    test('swallows a failing probe and keeps the cadence running', () {
      fakeAsync((async) {
        trackerWith().markRestored();
        probeFailure = StateError('the reader is gone');

        async.elapse(interval);

        expect(executor.inserts, 0);

        probeFailure = null;
        reported = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');
        async.elapse(interval);

        expect(executor.inserts, 1);
      });
    });

    test('stops writing once disposed', () {
      fakeAsync((async) {
        final tracker = trackerWith()..markRestored();
        reported = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');
        tracker.dispose();

        async.elapse(interval * 3);

        expect(executor.inserts, 0);
      });
    });
  });

  group('the final save', () {
    // Donor: "the last chance to persist: it skips the coalescing window"
    // (:297-304).
    test('writes forced, inside the coalescing window', () async {
      final tracker = trackerWith()..markRestored();
      reported = ItemProgress(fraction: 0.25, resumeToken: 'lesson:6#q1');
      await tracker.saveNow();

      reported = ItemProgress(fraction: 7 / 12, resumeToken: 'lesson:14#q3');
      await tracker.saveFinal();

      expect(executor.inserts, 2);
      expect(storedProgress(), reported);
    });

    // Donor: `saveFinalProgressFrom` (:365-388).
    test('takes a known position without asking the probe', () async {
      final tracker = trackerWith()..markRestored();
      final known = ItemProgress(fraction: 7 / 12, resumeToken: 'lesson:14#q3');

      await tracker.saveFinal(known);

      expect(probeCalls, 0);
      expect(storedProgress(), known);
    });

    test('saves even before the position was restored', () async {
      final tracker = trackerWith();

      await tracker.saveFinal(ItemProgress(fraction: 0.5));

      expect(executor.inserts, 1);
    });

    test('swallows a failing probe', () async {
      final tracker = trackerWith()..markRestored();
      probeFailure = StateError('the reader is gone');

      await tracker.saveFinal();

      expect(executor.inserts, 0);
    });
  });
}

/// The rows an [ItemProgressStore] write reaches, without a database.
///
/// `fake_async` drives this suite's cadence, so the store's executor must
/// settle on microtasks alone.
class _RecordingExecutor implements DatabaseExecutor {
  final Map<String, Map<String, Object?>> rows = {};
  int inserts = 0;
  int deletes = 0;

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    inserts++;
    rows[values['itemId']! as String] = values;
    return inserts;
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    deletes++;
    rows.remove(whereArgs!.single! as String);
    return deletes;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async => [for (final id in whereArgs!) ?rows[id]];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
