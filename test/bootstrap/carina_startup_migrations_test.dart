// The first three cases are fablum's `CoverFormatMigration` cases, re-expressed
// against the list runner that now owns the ran-flag bookkeeping.
import 'package:carina/carina.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CarinaStartupMigrations.runPending', () {
    test('runs the pass and marks the flag when it is unset', () async {
      var passes = 0;
      final marked = <String>[];

      await CarinaStartupMigrations(
        migrations: [
          CarinaMigration(id: 'cover_format_v1', run: () async => passes++),
        ],
        hasRun: (id) async => false,
        markRun: (id) async => marked.add(id),
      ).runPending();

      expect(passes, 1);
      expect(marked, ['cover_format_v1']);
    });

    test('does not run the pass when the flag is set', () async {
      var passes = 0;
      final marked = <String>[];

      await CarinaStartupMigrations(
        migrations: [
          CarinaMigration(id: 'cover_format_v1', run: () async => passes++),
        ],
        hasRun: (id) async => true,
        markRun: (id) async => marked.add(id),
      ).runPending();

      expect(passes, 0);
      expect(marked, isEmpty);
    });

    test('does not mark the flag when the pass throws', () async {
      final marked = <String>[];
      final failures = <String>[];

      await CarinaStartupMigrations(
        migrations: [
          CarinaMigration(
            id: 'cover_format_v1',
            run: () async => throw StateError('boom'),
          ),
        ],
        hasRun: (id) async => false,
        markRun: (id) async => marked.add(id),
        onError: (id, error, stack) => failures.add(id),
      ).runPending();

      expect(marked, isEmpty);
      expect(failures, ['cover_format_v1']);
    });

    test('runs in list order, each against its own flag', () async {
      final log = <String>[];
      final done = {'language_backfill_v1'};

      await CarinaStartupMigrations(
        migrations: [
          CarinaMigration(
            id: 'language_backfill_v1',
            run: () async => log.add('language'),
          ),
          CarinaMigration(
            id: 'cover_format_v1',
            run: () async => log.add('cover'),
          ),
        ],
        hasRun: (id) async => done.contains(id),
        markRun: (id) async => done.add(id),
        settleDelay: Duration.zero,
      ).runPending();

      expect(log, ['cover']);
      expect(done, {'language_backfill_v1', 'cover_format_v1'});
    });

    test('a throwing first pass does not stop the second', () async {
      final log = <String>[];
      final failures = <String>[];

      await CarinaStartupMigrations(
        migrations: [
          CarinaMigration(
            id: 'language_backfill_v1',
            run: () async => throw StateError('boom'),
          ),
          CarinaMigration(
            id: 'cover_format_v1',
            run: () async => log.add('cover'),
          ),
        ],
        hasRun: (id) async => false,
        markRun: (id) async {},
        onError: (id, error, stack) => failures.add(id),
        settleDelay: Duration.zero,
      ).runPending();

      expect(failures, ['language_backfill_v1']);
      expect(log, ['cover']);
    });

    test('settles between two passes that ran', () {
      fakeAsync((async) {
        final log = <String>[];
        var done = false;

        CarinaStartupMigrations(
          migrations: [
            CarinaMigration(
              id: 'language_backfill_v1',
              run: () async => log.add('language'),
            ),
            CarinaMigration(
              id: 'cover_format_v1',
              run: () async => log.add('cover'),
            ),
          ],
          hasRun: (id) async => false,
          markRun: (id) async {},
        ).runPending().then((_) => done = true);

        async.flushMicrotasks();
        expect(log, ['language'], reason: 'the second pass waits');

        async.elapse(const Duration(seconds: 3));
        expect(log, ['language', 'cover']);
        expect(done, isTrue);
      });
    });

    test('settles after a flag-skipped pass too', () {
      fakeAsync((async) {
        final log = <String>[];
        var done = false;

        CarinaStartupMigrations(
          migrations: [
            CarinaMigration(
              id: 'language_backfill_v1',
              run: () async => log.add('language'),
            ),
            CarinaMigration(
              id: 'cover_format_v1',
              run: () async => log.add('cover'),
            ),
          ],
          hasRun: (id) async => id == 'language_backfill_v1',
          markRun: (id) async {},
        ).runPending().then((_) => done = true);

        async.flushMicrotasks();
        // The delay is about the frames still being built, not only about the
        // pass before it: an upgrading install whose first pass is flagged
        // would otherwise start the second straight into its own first frames.
        expect(log, isEmpty, reason: 'the skipped pass still settles');

        async.elapse(const Duration(seconds: 3));
        expect(log, ['cover']);
        expect(done, isTrue);
      });
    });

    test('the default ledger writes carina.migration.<id>', () async {
      SharedPreferences.setMockInitialValues({});
      var passes = 0;

      final runner = CarinaStartupMigrations(
        migrations: [
          CarinaMigration(id: 'cover_format_v1', run: () async => passes++),
        ],
      );

      await runner.runPending();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('carina.migration.cover_format_v1'), isTrue);

      await runner.runPending();
      expect(passes, 1, reason: 'the persisted flag survives a second pass');
    });

    // The adoption case, measured on fablum: both passes already ran under
    // the app's own flags before carina's ledger existed, and re-running one
    // of them re-encodes every stored cover.
    test('skips a pass the app already ran under its own flag', () async {
      SharedPreferences.setMockInitialValues({
        'cover_format_migration_v1_done': true,
      });
      var passes = 0;

      await CarinaStartupMigrations(
        migrations: [
          CarinaMigration(
            id: 'cover_format_v1',
            run: () async => passes++,
            alreadyRan: _coverFormatRanBefore,
          ),
        ],
      ).runPending();

      final prefs = await SharedPreferences.getInstance();

      expect(passes, 0);
      expect(
        prefs.getBool('carina.migration.cover_format_v1'),
        isTrue,
        reason: 'the app is asked once, then carina owns the answer',
      );
    });

    test('runs a pass the app never ran under its own flag', () async {
      SharedPreferences.setMockInitialValues({});
      var passes = 0;

      await CarinaStartupMigrations(
        migrations: [
          CarinaMigration(
            id: 'cover_format_v1',
            run: () async => passes++,
            alreadyRan: _coverFormatRanBefore,
          ),
        ],
      ).runPending();

      expect(passes, 1);
    });
  });
}

// fablum's own run-once flag for the cover format pass, set by a release that
// shipped before carina's ledger existed.
Future<bool> _coverFormatRanBefore() async =>
    (await SharedPreferences.getInstance()).getBool(
      'cover_format_migration_v1_done',
    ) ??
    false;
