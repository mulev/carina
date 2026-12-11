# Remote catalog — the contract and the chrome

Carina browses a remote source of items you can acquire: it walks a trail of
levels, pages a list, narrows it by language and kind, searches it, remembers
where you were, and marks the rows your collection already holds. It does none
of the talking. The shape of a request, the grammar of a response and the
spelling of a media type belong to a dialect, and a dialect is something your
app supplies.

```dart
import 'package:carina/catalog.dart';
```

> The first half is the contract and the headless browsing state. The second,
> from *Drawing a source* on, is the chrome that draws it.

| Entry point | What it is |
|---|---|
| `CatalogSource` | The three questions carina asks a remote source |
| `CatalogFeed` / `CatalogEntry` / `CatalogLink` / `CatalogSubject` | One response, its rows, their links and their categories |
| `CatalogCapabilities` | What one source can be asked, as a storable document |
| `CatalogFetchError` | The ending one failed request got |
| `CatalogSession` / `CatalogPlace` / `CatalogCrumb` / `CatalogCrumbStack` | Where the reader is, and where they were left |
| `CatalogLevels` / `CatalogFrontPageController` | The loads one browsing session makes |
| `CatalogFilterOffer` / `CatalogFilterAnswers` / `CatalogFilterQuery` / `CatalogFilterSlot` | The two filter questions and what follows from them |
| `CatalogSearchController` / `CatalogSearchService` | One session's search field state, including the query text its field draws from |
| `OwnedItems` / `OwnedItemLookup` | Which rows on screen your collection already holds |
| `CatalogEntryDetail` | The detail responses a row opens into, unioned |
| `CatalogEntryGrouping` | Headings for a flat list, read off the rows |
| `CatalogBrowseSpec` | Everything one browsing session is configured with |
| `CatalogView` / `CatalogPage` / `CatalogSheet` | The session, and the two hosts it is mounted in |
| `CatalogBody` / `CatalogEntryList` / `CatalogEntryRow` / `CatalogEntryTile` | One level, in the shape the window calls for |
| `CatalogItemPage` / `CatalogAcquisitionController` / `CatalogAcquisitionStatus` | One row's own page, the acquire it starts, and the transfer the app answers per row |
| `CatalogSwitcher` / `CatalogSwitcherList` / `AddCatalogSourceDialog` | The saved sources, and the address that joins them |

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

Carina ships one implementation, in a library of its own:
[opds-dialect.md](opds-dialect.md). Importing it is the whole opt-in; an app
that browses something else never references it.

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

`fromStoredJson` never throws: a missing or unreadable document reads back as
`stranger`, and so does one written against a schema version this reader does
not know. The versions it knows are read rather than rejected — today's 3,
carina's first 1, and the 2 fablum shipped before the extraction, whose
`dialect` and `booksWayIn` are this document's `sourceDialect` and
`primaryWayIn`. A reader-added source therefore keeps its timeout, its language
codes and its search template across the upgrade instead of reverting to a
stranger's answers.

The numbering is fablum's, continued rather than restarted, because fablum
used 1 and 2 before carina existed. Its 1 is the one document this reader
refuses: fablum renumbered to 2 precisely because the kinds a version-1
document declares stopped meaning what they say, so such a record stays a
stranger and is re-derived. The `dialect` key is the tell — no document carina
writes carries it.

`refreshedFrom` re-derives only what one response can
prove — the dialect that read it, the language codes and kinds the rows the
record offers declare, and a primary way in those rows mark — and only ever
widens the two collections. Every one of the three reads the same filtered
list (`offersEntry`), so a row the record declines contributes neither a kind
nor a language. One response that happens to hold none of a kind is not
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

Four behaviours are easy to break and are pinned by tests:

- **A late response belongs to the level the reader has left.** Every load
  takes a generation; a response from an older one is dropped.
- **`loadNextPage` touches neither `isLoading` nor `currentUrl`.** The first
  would swap the list for a spinner and remount it at the top; the second
  would make a pull-to-refresh reload the newest page instead of the level.
- **A page that failed is not asked for again** until the level reloads.
- **A search whose own response never arrives keeps the query on its crumb.**
  A failed load leaves the previous level's feed in place, so the retitle in
  `search` takes a title only from a load that reported no error.

### Scrolling is the host's

`CatalogLevels` owns no scroll controller. The host tells it where its list
stands (`trackScroll`) and asks where to put the next one
(`restoreScrollOffset`, `keepPlaceAcrossBand`), clamping against its own
extent. That is what keeps this half of the facet free of widgets — and it is
also the honest split, because only the host knows how long the list turned
out to be.

Pull-to-refresh arms off the top of that position and nowhere else. The
`RefreshIndicator` over both shapes (`lib/src/catalog/catalog_entry_list.dart`)
is given the gesture by the SDK only when the drag starts with
`extentBefore == 0.0`, so a drag begun part-way down a level scrolls the level
to the top and refreshes nothing, however long the drag is. Both halves are
pinned by `test/catalog/catalog_entry_list_test.dart`, at the tablet width and
under the iOS physics, because that is the window and the platform where a
reader can reach the gesture at all.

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

`CatalogFilterPillRow` owns no padding of its own: the session insets it once,
`fromLTRB(md, 0, md, sm)` — 12 points either side, 8 under it — so the front
page, a narrowed level and the rail all leave the same gap between the pills
and whatever is drawn below them.

## Marking what you already have

```dart
Future<List<OwnedItemMatch?>> lookup(List<CatalogEntry> rows) async => [
  for (final match in await myCollection.matchAll([
    for (final r in rows) (r.title, r.author),
  ]))
    if (match == null)
      null
    else
      OwnedItemMatch(item: match.item, score: match.score),
];
```

`OwnedItems` runs that lookup **once per load**, never once per row, and again
with the whole merged list when a page appends. How a remote row is matched
against your collection — identifier, title and author, file hash — is your
question; carina only asks it. Pass a `Listenable` as `collectionChanges` and
an item added elsewhere marks its row without a reload.

## Drawing a source

One browsing session is one `CatalogView`. It takes a `CatalogBrowseSpec` —
the source, the controllers, and the words carina does not own — and hands its
body to whichever host mounted it:

```dart
CatalogPage(
  spec: CatalogBrowseSpec(
    source: myDialect,
    initialUrl: record.address,
    initialTitle: record.title,
    session: catalogSession,
    controllers: CatalogBrowseControllers(ownedItemLookup: lookup),
    kinds: myKinds,
    kindsOf: myKindsOf,
    labelOf: (link) => myFormatName(link.type),
    acquireLabel: l10n.addToLibrary,
    openLabel: l10n.read,
    onAcquire: (entry, link) => pipeline.acquire(entry, link),
  ),
  onSwitchSource: (anchorKey) => showMySwitcher(anchorKey),
)
```

`CatalogSheet` takes the same spec and a drag controller. Both hosts own a
frame and nothing else: the trail, the filters, the search, the paging and the
open item live in the session, so the two can never drift apart.

Both also take an `anchorKey`: a `GlobalKey` your app holds, put on the
source's name so a one-time note can point at it — hand the same key to
`GuidanceHost.anchorFor`. Pass none and the name still opens the switcher; the
key it hangs from is then carina's own.

| Surface | Draws |
|---|---|
| `CatalogFrontPage` | A source's own table of contents: its ways in, its items, its search field |
| `CatalogBody` | One level, in all of its states: loading, failed, empty, listed, paging |
| `CatalogEntryList` | That level as rows in a single column, as a grid of covers beside a rail |
| `CatalogTrailBar` | Where the reader is, with every earlier crumb tappable |
| `CatalogRail` / `CatalogShell` | The source's own controls beside the grid, and the pane when a window can hold one |
| `CatalogItemPage` | One row as the page the source's own response already describes |
| `CatalogSwitcherList` | Every saved source, with its tick and its removal |

The rail pins its head — the name, the field and the pills — above the ways in
wherever the window can hold it, and scrolls the whole thing where it cannot.
The short shape scrolls as **one child**, not as a list: a list is virtualised
however short it is, and in a window a keyboard has left nothing of it builds
none of its head, which disposes the search field the reader is typing into and
the text input connection their next keystroke would arrive on. The field also
carries one `GlobalKey` for the surface's lifetime, so moving between the front
page's slot and the rail moves its element rather than remaking it. Both are
pinned by `test/catalog/catalog_rail_test.dart` and `catalog_view_test.dart`.

A level that failed does not take the trail with it. `CatalogTrailBar.above`
puts the trail and the level body in one column, body second
(`lib/src/catalog/catalog_trail_bar.dart`), and the host mounts that column
once (`lib/src/catalog/catalog_item_host.dart`) — so the failure region, which
is built inside the body, replaces the list and nothing else. A search whose
response never arrived still shows its crumb, and the sentence beside it names
that same crumb. Pinned by
`test/catalog/acceptance/catalog_search_acceptance_test.dart`.

### Where the open item goes

Above the layout facet's pane threshold the open item is a right-hand pane;
below it, a sheet over the list. Moving between the two is not navigation —
`CatalogOpenItem` carries the same page and the same scroll offset across the
swap, and nothing refetches. Beside a pane the grid stays live, so opening a
second item while the first is up is ordinary interaction: the newest page owns
the trail's crumb, and the first one's `await` returns when it closes.

The host hands `CatalogOpenItem.show` a `CatalogItemPageSpec`: the title the
crumb wears and a builder taking the host's scroll controller.

The page's blocks are in one order, whatever the source answered: header,
action, description, **More information**, **Other formats (N)**, **More from
this catalog (N)**, then the credit row. A source supplies facts, never
structure, so a response holding less drops blocks rather than reordering what
is left. Pinned by `test/catalog/catalog_item_page_test.dart`.

### Five places to change what you see

1. **The theme.** Every surface draws through the design system, so your tokens
   reach it without naming the catalog at all.
2. **The breakpoints.** `CatalogBrowseSpec.breakpoints` is the layout facet's
   own value object: move a band and the rail, the grid and the pane follow.
   The catalog declares no width of its own — a test in
   `test/catalog/catalog_mount_rules_test.dart` enforces it.
3. **The injected collaborators.** `CatalogSource` answers the requests and
   `OwnedItemLookup` answers which rows you already hold.
4. **The words.** `labelOf`, `acquireLabel`, `openLabel`, `ownedLabel`,
   `capMarkOf`, `kindFootnote`, `rowKindOf`, `linkKindOf` and `preferredLink`
   are the app's: carina ships no media-type table and no format preference.
   `preferredLink` answers both ways — the link your button takes, or null for
   "this app can take none of these", which the item page says in a sentence
   naming the source and the format it does hold rather than offering a button
   that would fail. The format that sentence names is the source's own label
   for the file where it published a label-shaped one and `labelOf`'s word
   where it did not, the same `catalogLinkLabel` rule the acquisition rows
   follow. An item page for a source that published no file at all
   says the other sentence, which names no format because there is none.
   `capMarkOf` answers the words a row your own cap refuses carries, and
   `capListenable` is that cap as something to listen to, so a cap that moves
   while a level is on screen re-marks the rows already drawn. An app with no
   cap passes neither and its rows are the rows it always drew.
   `CatalogRowAcquisition` carries the same pair for transfers:
   `statusListenable` is the download manager as something to listen to, so an
   item page open while its own add runs turns its button into the progress
   bar and back — on the phone that page is a route of its own, which no
   rebuild of the surface behind it would reach. A surface that passes none
   keeps the page it was built with. `retryTooltip` is the word on a failed
   row's retry and `retrySemanticLabel` the sentence announced for it; an app
   with one string for both sends only the tooltip.
   `acquirableLinks` is which of a source's files this app can take at all,
   in the order it shows them: without it the item page lists every
   acquisition link the source published, and a format you cannot open is a
   row to tap and a transfer that cannot finish. `rowFileTypeOf` is the word
   a row carries for the file it offers — a source that titled its file
   "EPUB (no images)" is telling the reader something your word for the
   format would lose. `kindFootnote` reads the offer and the source's own
   name, so an app can say what a source does *not* hold; the offer's
   `kindsAreRecorded` is the only thing that makes such a sentence safe,
   because on a stranger an absent kind means "not yet seen".
   `CatalogFeed.saysNothingFound` takes the same `holdsItem` predicate the
   rest of the facet does: a one-row answer whose only file is a format you
   cannot open is the source saying nothing matched, and a relation test
   would read it as an ordinary list of one.
   `opensItemPage` is the narrower half of `holdsItem`, and the one question
   that decides whether a response published ways in at all: does *this row's
   own navigation link* lead to that item's page, rather than to a level? A
   source whose item rows carry a `related` link to the author's other books
   answers no, so its list keeps the order the source sent it and its rows keep
   the source's own note — where `holdsItem` alone would read "it offers a
   file" as "it is an item" and let carina group a list the source had already
   shaped. An app that answers nothing leaves both questions to `holdsItem`.
5. **Not mounting it.** The facet is one import. An app that browses nothing
   links none of it.

### A list, never a wheel

`CatalogFilterPickerSheet` is a list of rows. A wheel shows three rows of many
and fires on every settle, so scrolling a language dial sent a request per
settle — one of them for a language nobody chose. The sheet sends nothing until
a row is tapped, and it returns **the row** rather than its value, which is what
keeps "no narrowing" distinguishable from "closed without choosing". The device
locale decides the row the list opens on and nothing else. The case that holds
this is `scrolling the list answers nothing at all`; do not replace it.

### What the chrome asks the source for

One open of a source costs the root response, one capability probe, and one
request for the items behind its primary way in. Walking back to the front page
costs nothing, a rebuild costs nothing, and opening a row whose files are
already on it costs nothing. `test/catalog/acceptance/catalog_request_budget_test.dart`
pins every one of those numbers.

The record is read **before** the root, not after it: the root request is what
spends the timeout the record names, and a response that widens the record can
only do so when it was given one. The two are still one request — the OPDS
dialect serves `probe` and `fetch` from the same cache, so whichever asks
first pays for the parse and the other reads it
(`test/opds/opds_catalog_source_request_budget_test.dart`). A record that
cannot be read at all is `CatalogCapabilities.stranger` and never a failure:
nothing about a record may stop a source being browsed.

A tapped row's detail request spends that same record.
`CatalogAcquisitionController.capabilities` is a callback the host answers at
request time, not a value — the record is learned from the root response,
after the controller is built, which is why `CatalogLevels.capabilities` has
the same shape. It is required: a detail request made with
`CatalogCapabilities.stranger` still renders a page, read by whichever dialect
answers first rather than the source's own, so the omission is invisible on
screen.

### The saved-source list is live

`CatalogSwitcher.show` takes the rows as a `ValueListenable`, not a snapshot.
A reachability verdict that lands after the list opens belongs on its row, and
a source the app removed has to leave the list rather than keep a row that
still opens. The app holds the notifier; carina draws whatever is in it.

## Boundaries

| Belongs to | Not here because |
|---|---|
| [Layout](../layout.md) | `AdaptiveLayout` and every width, breakpoint and pane threshold live there; this facet declares none |
| [Acquisition](acquisition.md) | Retry, cooldown and progress are the download manager's; the catalog reads a status and calls back into it |
| Your dialect | Parsing, address schemes, media types, recorded fixtures — everything `CatalogCapabilities.sourceDialect` names |
| Your app | Entitlement and ownership arrive as injected predicates, never as a rule carina encodes |
