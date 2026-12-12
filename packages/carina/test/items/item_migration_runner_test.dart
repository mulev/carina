// Written TDD-first. fablum's six migration suites assert its own chain —
// categorization columns, OPDS capability records, audiobook bookmarks — none
// of which exists here. What carries over is the property set behind them, and
// above all the parity property: `database_helper.dart:118-124` documents a
// v1→v10 upgrade hitting "duplicate column name: authRef" because the create
// path and the upgrade path were two separate pieces of code. One path cannot
// drift from itself, and the parity case below is what holds carina to that.
import 'dart:io';

import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  final applied = <int>[];
  late Database db;

  ItemMigration step(int version, String sql) =>
      ItemMigration(version, (executor) async {
        applied.add(version);
        await executor.execute(sql);
      });

  List<ItemMigration> chain() => [
    step(1, 'CREATE TABLE items (id TEXT PRIMARY KEY)'),
    step(2, 'ALTER TABLE items ADD COLUMN author TEXT'),
    step(3, 'CREATE INDEX idx_items_author ON items(author)'),
  ];

  Future<List<Map<String, Object?>>> schemaOf(Database database) =>
      database.query(
        'sqlite_master',
        columns: ['type', 'name', 'sql'],
        orderBy: 'name',
      );

  setUp(() async {
    applied.clear();
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
  });

  tearDown(() => db.close());

  test(
    'replays steps in ascending version order, however they were given',
    () async {
      final steps = chain();
      final runner = ItemMigrationRunner([steps[2], steps[0], steps[1]]);

      await runner.onCreate(db, runner.targetVersion);

      expect(applied, [1, 2, 3]);
    },
  );

  test('targetVersion is the chain length', () {
    expect(ItemMigrationRunner(chain()).targetVersion, 3);
    expect(ItemMigrationRunner([chain().first]).targetVersion, 1);
    expect(ItemMigrationRunner(const []).targetVersion, 0);
  });

  test('onCreate leaves the same schema a staged upgrade does', () async {
    final runner = ItemMigrationRunner(chain());
    await runner.onCreate(db, runner.targetVersion);
    final created = await schemaOf(db);

    // `singleInstance` defaults to true, and every in-memory database shares
    // the one path, so the second open would otherwise hand back the first.
    final staged = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(staged.close);
    await runner.onUpgrade(staged, 0, 1);
    await runner.onUpgrade(staged, 1, 2);
    await runner.onUpgrade(staged, 2, runner.targetVersion);

    expect(await schemaOf(staged), created);
  });

  test(
    'onUpgrade from an intermediate version runs only the steps above it',
    () async {
      final runner = ItemMigrationRunner(chain());
      await runner.onUpgrade(db, 0, 1);
      applied.clear();

      await runner.onUpgrade(db, 1, runner.targetVersion);

      expect(applied, [2, 3]);
    },
  );

  test('onUpgrade runs nothing when the versions match', () async {
    final runner = ItemMigrationRunner(chain());
    await runner.onCreate(db, runner.targetVersion);
    applied.clear();

    await runner.onUpgrade(db, runner.targetVersion, runner.targetVersion);

    expect(applied, isEmpty);
  });

  group('chain validation', () {
    test('rejects a gap', () {
      expect(
        () => ItemMigrationRunner([chain()[0], chain()[2]]),
        throwsArgumentError,
      );
    });

    test('rejects a duplicate version', () {
      expect(
        () => ItemMigrationRunner([chain()[0], step(1, 'SELECT 1')]),
        throwsArgumentError,
      );
    });

    test('rejects a zero or negative version', () {
      expect(
        () => ItemMigrationRunner([step(0, 'SELECT 1')]),
        throwsArgumentError,
      );
      expect(
        () => ItemMigrationRunner([step(-1, 'SELECT 1')]),
        throwsArgumentError,
      );
    });
  });

  test('a failing step leaves the database at its old version', () async {
    final dir = await Directory.systemTemp.createTemp('carina_migration_');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'items.db');

    final v1 = ItemMigrationRunner([chain().first]);
    final first = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: v1.targetVersion,
        onCreate: v1.onCreate,
        onUpgrade: v1.onUpgrade,
      ),
    );
    await first.close();

    final v2 = ItemMigrationRunner([
      chain().first,
      ItemMigration(
        2,
        (executor) async => throw StateError('migration 2 failed'),
      ),
    ]);

    await expectLater(
      databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: v2.targetVersion,
          onCreate: v2.onCreate,
          onUpgrade: v2.onUpgrade,
        ),
      ),
      throwsA(isA<StateError>()),
    );

    final reopened = await databaseFactoryFfi.openDatabase(path);
    addTearDown(reopened.close);
    expect(await reopened.getVersion(), 1);
  });
}
