# The item store

Carina owns the `items` table and the chain of migrations that builds it. Your
app owns everything else about its rows — the extra columns, what they mean,
and where the database file lives.

```dart
import 'package:carina/items.dart';
```

| Entry point | What it is |
|---|---|
| `CarinaItemStore<T>` | The persistence contract. Back it with anything |
| `ItemRowCodec<T>` | Your item to a row, and back |
| `ItemSchema` / `ItemColumn` / `ItemColumnType` | The table: carina's columns plus yours |
| `ItemSort` / `ItemSortField` | A requested ordering, rendered as validated SQL |
| `ItemMigration` / `ItemMigrationRunner` | The chain that builds the database |
| `ItemWriteCoalescer` | Whether a write has to reach the disk |
| `SqfliteItemStore<T>` | The store over SQLite |

## The table

Seven columns, one per field of [`CarinaItem`](item-contract.md):

```sql
CREATE TABLE items (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  subtitle TEXT,
  cover TEXT,
  kind TEXT NOT NULL,
  addedAt INTEGER NOT NULL,
  openedAt INTEGER
)
```

The contract is the schema. A field added to `CarinaItem` is a migration here,
and nothing else in carina stores an item.

`cover` and `kind` are TEXT because your codec decides what goes in them.
Carina writes the string and reads it back; it never parses either. That is
what keeps `CoverSource`'s variants and your kind ids out of the framework.

One other table can appear beside `items`, and only if you ask for it:

```sql
CREATE TABLE carina_item_progress (
  itemId      TEXT PRIMARY KEY REFERENCES items(id) ON DELETE CASCADE,
  fraction    REAL NOT NULL DEFAULT 0.0,
  resumeToken TEXT
)
```

It exists only when you pass `ItemProgressStore.migration` in `migrations:`,
and the cascade means deleting an item deletes the position stored against it.
[Progress tracking](progress-tracking.md) covers the rest.

## Your own columns

Declare them, and the baseline migration emits them in the same `CREATE TABLE`:

```dart
final schema = ItemSchema(
  appColumns: [
    ItemColumn('author', ItemColumnType.text),
    ItemColumn('fileHash', ItemColumnType.text, indexed: true),
    ItemColumn('status', ItemColumnType.text, notNull: true, defaultValue: 'pending'),
  ],
);
```

`indexed: true` creates `idx_items_<name>`. Use it on the columns you filter by
on every import — fablum indexes `fileHash` and `epubIdentifier` because its
duplicate check runs once per imported file.

The column name reaches SQL by concatenation, because SQLite takes no parameter
in a column position. So `ItemColumn` rejects anything that is not a bare
identifier, and rejects a name that collides with one of carina's seven. Both
throw `ArgumentError` at declaration time, which is the only place a name can
be wrong.

Carina never names one of your columns. It renders the declaration, checks the
identifier, and treats the value as bytes.

### Two alternatives, and why neither won

**A side table keyed by item id** (`item_extras(itemId, key, value)`) is
typeless, so `NOT NULL` and `DEFAULT` disappear — and those are exactly how
fablum added columns to a populated table without rewriting it. It also cannot
carry an index, so every duplicate check becomes a full scan with a pivot on
top.

**An app-owned table joined on id** turns every collection read into a JOIN,
including the hot one: fablum sorts its library by `totalProgression`, an app
column, inside the same `ORDER BY` as the generic ones. Writes would need a
transaction per item and deletes a cascade.

Your columns live in carina's table, typed and indexable. If you need a 1:N
relation, create your own table in your own migration — carina runs the step
and knows nothing about the table it creates.

## Migrations

```dart
final store = SqfliteItemStore<Book>(
  factory: databaseFactory,       // yours: sqflite on mobile, FFI elsewhere
  path: await bookDatabasePath(), // yours: carina resolves no path
  schema: schema,
  codec: BookRowCodec(),
  migrations: [
    ItemMigration(2, (db) => db.execute('CREATE TABLE book_genres (…)')),
    ItemMigration(3, (db) => db.execute('ALTER TABLE items ADD COLUMN language TEXT')),
  ],
);
```

**Version 1 is carina's.** The store prepends `ItemMigration(1, schema.create)`,
so your first migration is version 2. Versions must run 1..n with no gap and no
duplicate; a chain that does not is an `ArgumentError` the moment you build the
store, not a surprise on somebody's three-year-old install.

**There is one code path.** A fresh database is an upgrade from version 0, so
`onCreate` replays the whole chain and `onUpgrade` replays the tail. The target
version is the chain's length — nothing to pin by hand.

That shape is a direct answer to a bug in the donor. fablum writes today's
schema in `_createDB` and replays steps in `_upgradeDB`, and the two drifted: a
v1 database upgrading straight to v10 hit `duplicate column name: authRef`,
which the code now guards with a version range nobody can verify by reading
(`database_helper.dart:118-124`). Two paths that produce a schema will
eventually disagree. One cannot.

A step that throws aborts the open, and the version stays where it was — sqflite
runs the chain inside a transaction.

One limit worth knowing: `ItemSchema` describes the **baseline**, so a column
you add in a later migration is not in `schema.hasColumn`. You can read it
through your codec and filter on it with `where:`, but `ItemSort.column` will
refuse to order by it. Declare the sort columns you need at version 1.

## Sorting

```dart
await store.all(sort: const ItemSort(ItemSortField.title));
await store.all(sort: const ItemSort.column('totalProgression', descending: true));
```

Title sorts carry `COLLATE NOCASE`; without it SQLite files every lowercase
title after every uppercase one. `ItemSort.column` validates the name against
the schema and throws if it is not declared — that check is the only thing
between a caller-supplied string and your SQL.

fablum pins `lastOpened` to `DESC` whatever the caller asked for. That is a
product decision, so it did not come along: pass `descending: true` to get the
same ordering.

## Searching

`search` scores title and subtitle in four tiers — exact title, title prefix,
title contains, subtitle contains — then applies your sort. `%`, `_` and `\` in
the query are escaped, so a search for `100%` matches a title containing `100%`
and nothing else.

`where`/`whereArgs` compose with the search, on `all`, on `count` and on
`search` alike. The predicate is yours, over your columns; carina passes it
through and never parses it. Arguments are bound, which is why accepting one is
safe.

## Coalesced writes

```dart
await store.update('item-7', {'position': '0.42'});              // may be dropped
await store.update('item-7', {'position': '0.42'}, force: true); // always lands
```

`update` returns true when the row was written and false when the call was
redundant or premature. One slot holds the most recent write: a write for
another item always lands, a repeat of the values already stored never does,
and a new value inside the window (two seconds by default) waits.

A null carries no special meaning: a values map is just values, and a nullable
column — a resume token, say — is an ordinary one. State the user just reset
has to reach the database, so clear it with `force`, which is what
`ItemProgressStore.write` does for a null progress.

Pass `force` at a moment whose state has to survive the app dying: a pause, a
stop, a dispose. fablum's reader autosaves every five seconds, and the window
sits below that on purpose, so a caller's deliberate rhythm is not what gets
throttled.

An app with a different write pattern passes its own:

```dart
SqfliteItemStore(…, coalescer: ItemWriteCoalescer(minWriteInterval: Duration.zero));
```

## Counting, and what carina will not do with the number

`count()` returns a number. `count(where: …)` returns a filtered one. Carina has
no opinion about either.

fablum's paywall runs `SELECT COUNT(*) FROM books` inside the premium feature —
a monetization rule reaching straight into the library's table. In carina the
rule is yours:

```dart
final atLimit = await store.count() > freeItemLimit;
```

Carina never learns what "too many" means.

## sqflite is opt-in, and the opt-in is real

Carina depends on **`sqflite_common`**, which is pure Dart. It is not
`sqflite`. The plugin carries Android, iOS and macOS code, and plugin
registration is not tree-shaken away — depending on it would mean every app
using carina ships SQLite native code, including the ones that never open a
store.

So the factory is yours to supply:

```dart
// mobile
import 'package:sqflite/sqflite.dart';
SqfliteItemStore(factory: databaseFactory, …);

// desktop, and every test
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
sqfliteFfiInit();
SqfliteItemStore(factory: databaseFactoryFfi, …);
```

Carina never touches a global `databaseFactory`, so there is no path that
quietly requires a plugin to have registered. `test/items/no_sqflite_plugin_test.dart`
fails the build if the plugin appears in `pubspec.yaml` or in any import, and if
anything under `lib/src/items/` reaches for a platform path API.

The path is yours too. Where your database lives is your decision —
`factory.getDatabasesPath()` and a join, an app-support directory, wherever.
fablum hard-codes `books.db`, which is precisely the kind of app detail that
must not cross into a framework.

## The connection, shared

```dart
final db = await store.database;
```

The open is lazy: constructing a store touches no file. The getter exists for
carina's own facets that contribute a table through `migrations` and have to
read it on the same connection — progress tracking and its
`itemId REFERENCES items(id)` is the first. `PRAGMA foreign_keys = ON` is set
on open, so a child table gets referential integrity without asking.

It is not a general escape hatch. An app reaching for it is writing SQL carina
will not migrate for it.

`close()` closes the database; the next call reopens it.
