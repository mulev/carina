# Progress tracking

How far through an item the user is, kept as two things: a number carina
understands and a string it never opens.

```dart
final progress = ItemProgress(fraction: 14 / 24, resumeToken: 'lesson:14#q3');
```

`fraction` is 0.0 to 1.0, and carina uses it — a card draws a bar with it, a
sort can order by it if you store it on the item row yourself. `resumeToken` is
yours. Carina writes the string, reads it back, and hands it over unexamined.

## Why the token is opaque

fablum's position is a Readium `Locator`. That type comes from
`package:flureadium`, so carina cannot name it without dragging a reading
engine into every app that uses the framework. A string it refuses to parse
costs carina nothing and costs you one `jsonEncode`.

| App | `fraction` | `resumeToken` |
|---|---|---|
| A reading app | `locator.locations.totalProgression` | `jsonEncode(locator.toJson())` |
| A tutoring app | lessons done ÷ lessons in the course | `'lesson:14#q3'` |
| A garden app | days since planting ÷ days to harvest | `'photo:2026-03-11T08:14Z'` |

The donor's repository already took the locator as a `String` and opened it for
exactly one field, `locations.totalProgression`
(`book_progress_repository.dart:40-55`). Carina asks for that number as a
parameter instead, so the parse disappears and the dependency goes with it.
`test/items/progress_resume_flow_test.dart` resumes from `lesson:14#q3`, which
is not valid JSON on purpose: the donor's parse would have zeroed the fraction
on it, and the test fails the day somebody reintroduces one.

The fraction is normalised on construction. A non-finite value becomes `0.0`
and anything outside the range is clamped, because the value lands in a SQLite
`REAL` and a NaN there cannot be read back.

## A table of its own

```sql
CREATE TABLE carina_item_progress (
  itemId      TEXT PRIMARY KEY REFERENCES items(id) ON DELETE CASCADE,
  fraction    REAL NOT NULL DEFAULT 0.0,
  resumeToken TEXT
)
```

fablum keeps progress on the book row (`books.readingProgress`,
`books.totalProgression`). Carina does not, for three reasons.

The item is a contract, not a model. Columns on the item row would oblige
every app type implementing `CarinaItem` to carry a fraction and a token it
never asked for, and oblige your codec to read and write them.

It stays opt-in. The table exists only if you pass the migration:

```dart
SqfliteItemStore<Course>(…, migrations: [ItemProgressStore.migration]);
```

No migration, no table, no write path. See
[the item store](item-store.md#migrations) for where version 2 comes from.

And the write shape is different. Progress is the hottest write in the system —
once every five seconds for as long as an item is open. A two-column
`INSERT OR REPLACE` on a narrow table cannot collide with the item row's own
writes: a title edit, a cover refresh, an `openedAt` stamp.

The cost is real: a grid of cards becomes an N+1 read, which the column layout
would have given you free. `readAll(ids)` is the answer, one
`WHERE itemId IN (…)` per grid build.

```dart
final byId = await progress.readAll(items.map((item) => item.id));
```

The foreign key is what the separate table buys back. Deleting an item takes
its progress with it, because the store sets `PRAGMA foreign_keys = ON` when it
opens the connection.

## Writing, and what gets dropped

`ItemProgressStore` takes the connection the item store opened — the one the
foreign key and the migration live on:

```dart
final progress = ItemProgressStore(database: await courses.database);
```

The drop-or-write decision is not this store's. It belongs to
`ItemWriteCoalescer`, the same rule the item store uses for partial updates;
[Coalesced writes](item-store.md#coalesced-writes) describes it. `write`
returns true when the row was written and false when the call was redundant or
premature.

Two rules the coalescer cannot see stay here. A null progress clears the row
and is never dropped, because losing a clear leaves behind the position the
user just reset. And the write is recorded after the statement succeeds, so a
throw leaves the next call free to retry.

Pass `force: true` at a moment whose position has to survive the app dying: a
pause, a close, a screen dispose.

## The cadence

`ItemProgressTracker` decides when to ask; you decide what to answer with.

```dart
final tracker = ItemProgressTracker(
  itemId: course.id,
  store: progress,
  probe: () async => ItemProgress(
    fraction: player.lesson / course.lessons,
    resumeToken: 'lesson:${player.lesson}#${player.question}',
  ),
);

final resumeFrom = await tracker.restore();   // null the first time
await player.seekTo(resumeFrom);
tracker.markRestored();                       // starts the five-second cadence
```

`markRestored()` is not ceremony. Until you call it, a tick would probe the
opening position and overwrite the one you are in the middle of restoring.

Set `isSuspended` while something else owns the position — a seek, a chapter
jump, a page animation. A probe answered mid-move reports where the user is
not. The donor calls this flag `isNavigating`
(`reader_progress_controller.dart:24`).

On the way out:

```dart
await tracker.saveFinal();        // asks the probe, writes forced
await tracker.saveFinal(known);   // writes forced, probe never asked
tracker.dispose();
```

Pass `known` when whatever answers the probe is already tearing down. The
donor needed two methods for this (`saveFinalProgress` and
`saveFinalProgressFrom`); the difference is only whether the caller already
holds the position, which an optional argument says more plainly.

A probe that throws is logged on the `PROGRESS` channel and swallowed. An
autosave must never take down the screen the user is reading on.

## What carina does not do

It does not re-stamp `openedAt` on every progress write. fablum does
(`book_progress_repository.dart:43`), which keeps a book at the top of a
recently-opened sort for as long as it is open. In carina `openedAt` belongs to
`CarinaItem`, and stamping it is the item store's job when the item is opened.
If you want the donor's behaviour, call `store.update` yourself; carina's
progress write touches the progress table and nothing else.

It also ships no format converters. Turning a Readium locator or a PDF page
into a fraction and a token is app work, and the type being converted is a type
carina is not allowed to name.
