# Remote catalog — the contract

Carina browses a remote source of items you can acquire: it walks a trail of
levels, pages a list, narrows it by language and kind, searches it, remembers
where you were, and marks the rows your collection already holds. It does none
of the talking. The shape of a request, the grammar of a response and the
spelling of a media type belong to a dialect, and a dialect is something your
app supplies.

```dart
import 'package:carina/catalog.dart';
```

> This page covers the contract and the headless browsing state. The chrome
> that draws it arrives with Phase 21b and is documented below it.

| Entry point | What it is |
|---|---|
| `CatalogSource` | The three questions carina asks a remote source |
| `CatalogFeed` / `CatalogEntry` / `CatalogLink` / `CatalogSubject` | One response, its rows, their links and their categories |
| `CatalogCapabilities` | What one source can be asked, as a storable document |
| `CatalogFetchError` | The ending one failed request got |
| `CatalogSession` / `CatalogPlace` / `CatalogCrumb` / `CatalogCrumbStack` | Where the reader is, and where they were left |
| `CatalogLevels` / `CatalogFrontPageController` | The loads one browsing session makes |
| `CatalogFilterOffer` / `CatalogFilterAnswers` / `CatalogFilterQuery` / `CatalogFilterSlot` | The two filter questions and what follows from them |
| `CatalogSearchController` / `CatalogSearchService` | One session's search field state |
| `OwnedItems` / `OwnedItemLookup` | Which rows on screen your collection already holds |
| `CatalogEntryDetail` | The detail responses a row opens into, unioned |
| `CatalogEntryGrouping` | Headings for a flat list, read off the rows |

## The source seam

```dart
abstract interface class CatalogSource {
  Future<CatalogFeed> fetch(Uri address, {CatalogCapabilities caps});
  Future<CatalogFeed> search(String terms, {required CatalogCapabilities caps});
  Future<CatalogCapabilities> probe(Uri root);
}
```

Three members, and your implementation is free to be anything behind them: an
HTTP client over a feed document, a JSON API, a local fixture in a test. Build
it on [`HttpService`](services.md) and you inherit carina's timeouts and
redirect handling for free.

Two rules make the seam worth having:

- **Failures are named, never raw.** Throw a `CatalogFetchError` subtype —
  `CatalogFetchError.fromStatus(code, url)` maps a status code to one — and
  every surface can say what happened and offer the one way out that ending
  has. Anything else is read as `CatalogNetworkError`.
- **`probe` never throws to say "I don't know".** A source that documents
  nothing answers `CatalogCapabilities.stranger`, which carries the careful
  answer to every question, and it still opens and still browses.

## The response shape

A `CatalogFeed` is what the source called it, the rows in it, and the ways on
from it. A `CatalogEntry` is one row and the links that row carries. Carina
reads links by **relation**, never by media type:

| Question | Answered by |
|---|---|
| Does this row offer a file? | `entry.acquisitionLinks` — the four acquisition relations |
| Does this row lead somewhere? | `entry.navigationLink` — a navigating relation, or `kind=navigation` in the media type |
| Where is its artwork? | `entry.coverUrl` — the first image or thumbnail relation |
| What did the source file it under? | `entry.subjects`, and `entry.subjectLabels` for the ones that name a subject |
| Where else did the source point? | `entry.relatedLinks`, `entry.wayOutFor(subject)`, `feed.waysOut` |

**Variants are never collapsed.** A source that publishes three editions of one
item published three, and hiding two is lying about what it holds. Which one
your app would take is your app's answer, made from its own `ItemKind` list.

### What is deliberately not in here

- **No format table.** Carina ships no `epub`/`pdf`/`audio` enum, no extension
  list and no media-type map. The donors this framework was extracted from
  already disagreed about theirs, so neither could have been shipped. Your
  kinds are an [`ItemKindRegistry`](item-contract.md), and the two questions
  that need it arrive as parameters: `CatalogEntryPredicate` ("is this row an
  item?") and `CatalogEntryKinds` ("which kinds does this row declare?").
- **No host name.** Not in a constant, not in a branch, not in a default. The
  address of a source belongs to the app that saved it.
- **No dialect.** `CatalogCapabilities.sourceDialect` is an opaque `String`
  carina stores and hands back; only your implementation reads it.

`test/catalog/no_dialect_in_catalog_test.dart` is that paragraph, executable:
it fails on any code line under `lib/src/catalog/` carrying a host, a dialect
name or a media-type literal.

## What a source can be asked

`CatalogCapabilities` is one JSON document per saved source — your app stores
it, carina reads and rewrites it:

```dart
final record = CatalogCapabilities.fromStoredJson(row.capabilities);
// …browse…
await db.write(row.id, record.refreshedFrom(root, kindsOf: myKindsOf).encode());
```

`fromStoredJson` never throws: a missing, unreadable or older-schema document
reads back as `stranger`. `refreshedFrom` re-derives only what one response can
prove — the dialect that read it, the language codes and kinds its rows
declare, and a primary way in the response itself marks — and only ever widens
the two collections. One response that happens to hold none of a kind is not
evidence that the source has none.

## Browsing

`CatalogFrontPageController` runs one open of a source: the root, the record,
and the items. It settles into one of six states (`opening`, `halfOpen`,
`open`, `noRoot`, `noItems`, `nothingToShow`), and the ways in go live before
the items do. A source whose record names a primary way in costs two requests;
a stranger costs one per way in until one holds items, and
`rememberPrimaryWayIn` is your hook to write that answer down so the walk runs
once per source rather than once per open.

`CatalogLevels` owns everything below the front page — a folder, a search, a
filtered list, a page two — and `CatalogCrumbStack` owns where the reader is.
They are split because the trail has its own rules and none of them need a
network: `CatalogCrumbStack` is synchronous, holds no `CatalogSource`, and can
be driven end to end in a unit test.

Three behaviours are easy to break and are pinned by tests:

- **A late response belongs to the level the reader has left.** Every load
  takes a generation; a response from an older one is dropped.
- **`loadNextPage` touches neither `isLoading` nor `currentUrl`.** The first
  would swap the list for a spinner and remount it at the top; the second
  would make a pull-to-refresh reload the newest page instead of the level.
- **A page that failed is not asked for again** until the level reloads.

### Scrolling is the host's

`CatalogLevels` owns no scroll controller. The host tells it where its list
stands (`trackScroll`) and asks where to put the next one
(`restoreScrollOffset`, `keepPlaceAcrossBand`), clamping against its own
extent. That is what keeps this half of the facet free of widgets — and it is
also the honest split, because only the host knows how long the list turned
out to be.

### Where the reader was

`CatalogSession` holds one `CatalogPlace` per source address, in memory, for
the life of the process: the trail, the deepest crumb's scroll offset, the two
filter answers, and the row whose page is open. Nothing reaches disk — a cold
launch opens the last-used source at its front page with both pills
unanswered, which is what an empty map gives for free. Construct one, hand it
in, and a route that dies on a switch does not take the place with it.

## The two filter questions

A source answers what it documents; the app answers the rest. `CatalogFilterOffer`
is where that is decided, per question and per kind:

| Mechanism | Means |
|---|---|
| `source` | The source documents a query token, or publishes an index |
| `rows` | The rows on screen declare it themselves |
| `none` | Nothing can answer; the pill is not drawn |

A question with one answer is not asked — the picker's "any" row plus a single
value is a control that can only be set to what the screen already shows.

`CatalogFilterQuery.apply` is the one place an address is composed, and it
composes only tokens the record itself can produce, so applying it twice
changes nothing and one source's syntax is never sent to another. It touches
no other parameter: answering a language while "Latest" is the way in returns
that language, newest first.

`CatalogFilterSlot` holds the answers for one visit. They live there rather
than in a widget because the pills move between the front page and the row
above a narrowed list, and state in either would be thrown away with the
widget that held it.

## Marking what you already have

```dart
Future<List<OwnedItemMatch?>> lookup(List<CatalogEntry> rows) async =>
    myCollection.matchAll([for (final r in rows) (r.title, r.author)]);
```

`OwnedItems` runs that lookup **once per load**, never once per row, and again
with the whole merged list when a page appends. How a remote row is matched
against your collection — identifier, title and author, file hash — is your
question; carina only asks it. Pass a `Listenable` as `collectionChanges` and
an item added elsewhere marks its row without a reload.

## Boundaries

| Belongs to | Not here because |
|---|---|
| [Layout](../layout.md) | `CatalogLayout` and every width, breakpoint and pane threshold live there; this facet declares none |
| [Acquisition](acquisition.md) | Retry, cooldown and progress are the download manager's; the catalog reads a status and calls back into it |
| Your dialect | Parsing, address schemes, media types, recorded fixtures — everything `CatalogCapabilities.sourceDialect` names |
| Your app | Entitlement and ownership arrive as injected predicates, never as a rule carina encodes |
