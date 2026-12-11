import 'package:sqflite_common/sqlite_api.dart';

/// One step of a migration chain, run against the database being opened.
typedef ItemMigrationStep = Future<void> Function(DatabaseExecutor db);

/// A numbered step in the chain that builds an app's database.
class ItemMigration {
  /// Declares the step that takes the database to [version].
  const ItemMigration(this.version, this.up);

  /// The version this step produces. Version 1 is carina's baseline table, so
  /// an app's own first migration is version 2.
  final int version;

  /// The work the step performs.
  final ItemMigrationStep up;
}

/// Replays an ordered migration chain to bring a database to its target
/// version.
///
/// One code path serves both create and upgrade. The donor keeps two — a
/// `_createDB` that writes today's schema and an `_upgradeDB` that replays
/// steps — and they drifted: a v1 database upgrading straight to v10 hit
/// "duplicate column name: authRef", which `database_helper.dart:118-124`
/// documents and guards with a version range nobody can verify by reading.
/// A fresh database here is an upgrade from version 0, so there is no second
/// path to disagree with.
class ItemMigrationRunner {
  /// Sorts [migrations] by version and rejects a chain that is not 1..n.
  ///
  /// A gap, a duplicate or a zero is a construction-time error rather than a
  /// runtime surprise on somebody's three-year-old install.
  ItemMigrationRunner(List<ItemMigration> migrations)
    : _migrations = List.unmodifiable(
        migrations.toList()..sort((a, b) => a.version.compareTo(b.version)),
      ) {
    for (var i = 0; i < _migrations.length; i++) {
      if (_migrations[i].version != i + 1) {
        throw ArgumentError(
          'Migration versions must run 1..n with no gap or duplicate; '
          'found ${_migrations.map((migration) => migration.version).toList()}',
        );
      }
    }
  }

  final List<ItemMigration> _migrations;

  /// The version the chain produces. Derived, so there is no constant to pin
  /// by hand — the donor's test harness pins one (`database_helpers.dart:9`)
  /// precisely because its two paths could disagree.
  int get targetVersion => _migrations.length;

  /// Builds a database that does not exist yet, as an upgrade from zero.
  Future<void> onCreate(Database db, int version) => onUpgrade(db, 0, version);

  /// Replays the steps above [oldVersion] and up to [newVersion].
  Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (final migration in _migrations) {
      if (migration.version > oldVersion && migration.version <= newVersion) {
        await migration.up(db);
      }
    }
  }
}
