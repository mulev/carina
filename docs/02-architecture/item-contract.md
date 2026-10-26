# The item contract

Carina never defines an item class. It defines what it needs to *read* from
one, and your model implements that.

```dart
import 'package:carina/items.dart';
```

| Entry point | What it is |
|---|---|
| `CarinaItem` | The seven getters every collection widget reads |
| `CoverSource` / `FileCover` / `AssetCover` / `NetworkCover` / `GeneratedCover` | Where a cover image comes from |
| `ItemKind` | One kind of item your app declares |
| `ItemKindRegistry` | Your kinds, and the lookups carina runs over them |
| `ItemImportResult` and its four outcomes | What happened when one item was added |
| `DuplicateConfidence` | How sure a duplicate check was |

## The contract

```dart
abstract interface class CarinaItem {
  String get id;
  String get title;
  String? get subtitle;
  CoverSource? get cover;
  ItemKind get kind;
  DateTime get addedAt;
  DateTime? get openedAt;
}
```

Seven getters, no fields, no constructor, no serialization. Your model keeps
its own typed fields and its own storage; it answers these seven questions on
top.

Why each one is here, and not one more:

- **`id`** — a string, not an int. Both donor apps key on a sqlite rowid that
  is null until insert, which carina cannot use: an entry in a remote catalog
  has no rowid and is still an item. A string holds a rowid (`'$rowid'`), a
  uuid and an OPDS entry id with no adapter, and your `fromMap`/`toMap` keep
  the typed column either way.
- **`title`** — the primary label. The only field with no null case.
- **`subtitle`** — a getter rather than a stored field, because the apps map it
  from something they already hold: an author, a species' latin name. Storing
  it would make both of them duplicate data.
- **`cover`** — see [below](#covers). Null means "no cover"; it is not the same
  as asking for generated art.
- **`kind`** — which of *your* declared kinds this is. Carina ships none.
- **`addedAt`** / **`openedAt`** — `DateTime`, not epoch milliseconds. The apps
  store ints; converting at the boundary is one line, and every carina widget
  that sorts or formats a date would otherwise do the conversion itself.

What deliberately stayed out:

| Field the donors have | Why it is not on the contract |
|---|---|
| `filePath` | A plant has no file. The app keeps the path; the phases that copy files take it as an argument. |
| `fileHash` | Dedup input. The app computes it and the import pipeline reads it from the app, not from the contract. |
| `language` | fablum has it, komiro does not — one consumer, so it stays in the app. |
| `categorizationStatus`, `categorizationRetries` | Book-domain business logic. |
| `totalPages`, `readingProgress`, `isCompleted`, `totalProgression` | Progress is its own seam, landing in a later phase. It is not an eighth getter. |

## Covers

```dart
sealed class CoverSource {
  const factory CoverSource.file(String path) = FileCover;
  const factory CoverSource.asset(String path) = AssetCover;
  const factory CoverSource.network(String url) = NetworkCover;
  const factory CoverSource.generated() = GeneratedCover;
}
```

Four variants, one closed set, so a renderer can `switch` over it with no
`default` arm and the compiler reports the arm you forgot.

| Variant | When to return it |
|---|---|
| `FileCover` | The image is on disk — a downloaded cover, a photo the user took. |
| `AssetCover` | The image ships with the app. |
| `NetworkCover` | An `http`/`https` URL, **or** a `data:` URI. Both donors already carry both in one string and branch at decode time, so splitting them here would invent a distinction neither app makes. |
| `GeneratedCover` | Draw art derived from the item's own title. It carries no payload, because the title is already on the item. |
| `null` | There is no cover; draw your placeholder. |

File and asset are separate variants because they load through different
widgets — `Image.file` and `Image.asset`.

The variants have no `==`: two `FileCover`s with the same path are equal only
when they are the same const instance. Compare the payload if you need to
compare covers.

## Kinds are yours

```dart
const epub = ItemKind(
  id: 'epub',
  displayName: 'EPUB',
  extensions: ['epub'],
  mimeTypes: ['application/epub+zip', 'application/epub3+zip'],
  magicBytes: [0x50, 0x4B], // ZIP (PK)
  icon: Icons.menu_book,
);

const kinds = ItemKindRegistry([epub, pdf, audiobook]);
```

`id` is stable, lowercase, and persisted — it is what goes in your database
column, and a user never sees it. `displayName` is what the user sees, already
localized by you: this layer sits upstream of carina's own localization, so a
string here is a parameter rather than a key. One donor derives the label with
`name.toUpperCase()` inside a widget, which is a presentation decision hiding
in the wrong place; carina asks you for the string instead.

`extensions`, `mimeTypes` and `magicBytes` default to empty. A garden app's
kinds are `succulent`, `fern`, `tree` — no extension, no MIME type, nothing to
validate. They are not required fields for exactly that reason.

`matchesBytes` answers whether a file's leading bytes match the kind. A kind
with no `magicBytes` accepts anything, which is how a non-file kind behaves.

### Why a registry, and not constants in carina

Two real apps, the same file, different lists:

| App | `SupportedFormat.all` |
|---|---|
| fablum | `[epub, pdf, audiobook]` |
| komiro | `[epub, pdf, cbz, divina]` |

Neither list is carina's to ship. The donors' lookups were all `static` over a
`static const all`, which is the same hidden state that makes the list
uncuttable; `ItemKindRegistry` is an instance holding the list you pass it, and
that is the whole difference.

One literal drove four separate behaviours in the donor apps. Each is a place
where carina now asks rather than decides:

| # | Consumer | Was | Is |
|---|---|---|---|
| 1 | File picker | `SupportedFormat.allExtensions` | `registry.extensions` |
| 2 | Folder scanner | `SupportedFormat.allDottedExtensions` | `registry.dottedExtensions` |
| 3 | Catalog MIME lookup and its label | `SupportedFormat.fromMimeType` and `name.toUpperCase()` | `registry.fromMimeType` and `kind.displayName` |
| 4 | Free-tier gate | `_freeFormats = {'epub','pdf'}` | an injected `bool Function(ItemKind)` — carina ships no free-tier list |

`test/items/consumer_seam_test.dart` asserts all four against both apps' kind
lists, so the answers each app gets today are the answers it gets through the
registry.

`fromExtension` takes an extension **without** a dot and `fromDottedExtension`
one **with** it; the second returns null when the dot is missing, so passing
the wrong form fails loudly instead of silently missing. `fromMimeType` matches
by containment, because a server may append parameters such as
`;profile=opds-1.2`.

## Import results

```dart
sealed class ItemImportResult<T extends CarinaItem> { }
```

Five outcomes: `ItemImportSuccess` (the item was persisted),
`ItemImportDuplicate` (a match already exists; it carries the copied file,
which is also the handle the acquisition pipeline takes back to add the item
anyway or delete the copy), `ItemImportFailure` with an optional `error`,
`ItemImportRefused` — the app's admission check said no, and `reason` is its
own already-localized sentence — and `ItemImportLimitReached`, a failure that
carries `currentCount`, `limit` and `attemptedCount`. Carina carries the
numbers; what the limit is, and what it costs to lift, are yours.

Being sealed is the point: a `switch` over a result is exhaustive, and adding
an outcome later breaks every caller that has not handled it.

`DuplicateConfidence` is `definitive` for a hash or identifier match, and
`high`/`low` for a similarity score. The score-to-band mapping lives with the
threshold it reads, in the import pipeline, not on the enum.

## A worked second domain

The abstraction holds only if something that is not a book fits without
bending. A garden app:

```dart
class Plant implements CarinaItem {
  const Plant({
    required this.id,
    required this.species,
    required this.kind,
    required this.addedAt,
    this.photoPath,
    this.lastWatered,
    this.openedAt,
  });

  @override final String id;
  @override final ItemKind kind;
  @override final DateTime addedAt;
  @override final DateTime? openedAt;

  // App-owned, typed, invisible to carina.
  final Species species;
  final String? photoPath;
  final DateTime? lastWatered;

  @override String get title => species.commonName;
  @override String? get subtitle => species.latinName;

  @override
  CoverSource? get cover {
    final path = photoPath;
    return path == null ? const GeneratedCover() : CoverSource.file(path);
  }
}
```

`lastWatered` has no contract home and needs none — the app's own detail widget
reads it, and nothing in carina knows it exists. The same code lives in
`test/items/carina_item_test.dart` beside a book-shaped implementation, because
a worked example that only appears in a document is worth nothing.

## Where the type parameter goes

At the collection boundary, so your widgets get your model back:

```dart
void showCollection<T extends CarinaItem>(
  List<T> items,
  List<ItemAction> Function(T item) actions,
);
```

In a leaf widget, never:

```dart
Widget buildTitle(CarinaItem item) => Text(item.title);
```

A leaf reads the contract and nothing else. Threading `T` into it would make
every tile generic for no gain, and the first widget that needs a *mixed* list
could not be written at all.

## Testing with items

`test/helpers/test_item.dart` carries `TestItem` and the `testItem()` builder —
every field defaulted, so a test names only the field its case is about. It is
deliberately shapeless. When you need a *concrete* second domain, write a small
class like `Plant` in the suite that needs it.

`test/helpers/donor_item_kinds.dart` holds the two apps' real kind lists and
the garden app's, in one place, so the assertions that depend on those facts
cannot drift apart.
