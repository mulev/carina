# OPDS — one dialect behind the catalog contract

[catalog.md](catalog.md) describes the three questions carina asks a remote
source and the chrome built on the answers. It never says who answers them.
This facet is one answer: OPDS, the Atom-based catalog protocol, implemented
against `CatalogSource` and shipped in a library of its own.

```dart
import 'package:carina/opds.dart';
```

| Entry point | What it is |
|---|---|
| `OpdsCatalogSource` | The `CatalogSource` an app registers to browse OPDS |
| `OpdsEntryDialect` / `StandardEntryDialect` / `GutenbergEntryDialect` | The three per-catalog readings — `OpdsTitleReading`, `OpdsAuthorReading`, `OpdsDescriptionReading` — and the two dialects carina ships |
| `OpdsFeedParser` | One Atom document into one `CatalogFeed` |
| `parseOpdsFeed` / `OpdsFeedParseRequest` | The same parse, on a background isolate |
| `OpdsSearchTemplate` | An OpenSearch description, reconciled with the catalog's own origin |
| `OpdsLanguageNames` / `OpdsSubjectVocabulary` | The two tables this protocol's catalogues are written against |

## Opting in

Nothing in `package:carina/carina.dart` imports this facet. `runCarina()` never
constructs the source and never registers it, so an app that browses something
else does not reference the parser, the dialects or the language table, and the
tree shaker drops all of it. Wiring is handing the source to the catalog, where
the app already builds its browse spec:

```dart
CatalogPage(
  spec: CatalogBrowseSpec(
    source: OpdsCatalogSource(),
    initialUrl: myCatalogFrontPage,
    /* … */
  ),
);
```

`test/opds/opds_facet_boundary_test.dart` is what keeps that true: it fails if
any file under `lib/src/` outside `lib/src/opds/` names the facet, if
`lib/carina.dart` exports it, or if a facet file is unreachable through the
barrel. The `xml` dependency is still in every consumer's dependency graph —
carina is one package — but that is a resolution, not weight in the binary.

## The dialect seam is three field readings

An OPDS catalog leaves three things to whoever generates the feed: how a title
is spelled, where the author is filed, and what a description block contains.
Everything else is the protocol, and the protocol is the same everywhere.

```dart
abstract interface class OpdsEntryDialect {
  OpdsTitleReading readTitle(String rawTitle);
  OpdsAuthorReading readAuthor({
    required String? authorName,
    required String? content,
  });
  OpdsDescriptionReading splitDescription(String markup);
}
```

`OpdsFeedParser` holds exactly one of these, chosen once, and calls it on every
entry. No catalog's name appears anywhere in the parser.

This shape was chosen against the alternative, which both of carina's donor
apps had already written. One of them put the extension point on `parse`
itself: a base class with one abstract method, and a subclass per catalog. Two
subclasses, 115 and 159 lines, whose `parse` bodies were identical line for
line and whose eight private helpers were copies of each other. The real
differences were the three readings above. The copy had already cost something
measurable: a URL guard that had to be fixed once was fixed in one of the two
files and not the other, because nothing made them one piece of code.

So the rule is: a catalog with a quirk writes an `OpdsEntryDialect`, never a
parser.

## Writing a third dialect

Implement the interface and pass it in. Carina's own two are the examples of
both ends — one that changes nothing, one that changes everything it can.

```dart
class MyLibraryDialect implements OpdsEntryDialect {
  const MyLibraryDialect();

  @override
  OpdsTitleReading readTitle(String rawTitle) => OpdsTitleReading(
    title: rawTitle.replaceAll(RegExp(r'\s*\[\d+\]$'), ''),
  );

  @override
  OpdsAuthorReading readAuthor({
    required String? authorName,
    required String? content,
  }) => OpdsAuthorReading(author: authorName);

  @override
  OpdsDescriptionReading splitDescription(String markup) =>
      OpdsDescriptionReading(lead: markup);
}

final source = OpdsCatalogSource(
  dialects: {
    ...OpdsCatalogSource.defaultDialects,
    'mylibrary': const MyLibraryDialect(),
  },
);
```

A dialect answers all three readings — the interface requires every one — and
leaves out the fields it has no answer for: this one never discloses a
language, never claims the content as the author and never files details, so
it names none of those fields. Carina can add a third field to any of the
three readings without touching this example.

The key is yours to choose. It is what `CatalogCapabilities.sourceDialect`
stores, and carina never reads it — the facet is the only code that interprets
it.

**An implementation crosses an isolate boundary with every parse.** `compute`
copies the `OpdsFeedParseRequest`, dialect included, so the object must be
sendable: no platform channels, no open sockets, no captured `BuildContext`.
A `const` instance whose only state is `static` — both of carina's — is the
intended shape. The three readings never cross: the parser produces them
inside the isolate and only the finished `CatalogFeed` comes back, so the
constraint is on the dialect's own state, not on what it answers with.

## Selection comes from the record, never from the address

The obvious way to pick a dialect is to look at the host a feed came from. It
is wrong in both directions: a mirror of a quirky catalog served from another
host gets the plain reading, and anything else served from the quirky host gets
the quirks. It also costs a test on every single response.

`OpdsCatalogSource` takes the key from `CatalogCapabilities.sourceDialect`. If
that parse fails, it tries every other registered dialect and returns the one
that worked, so `probe` can report it and the caller can store it. A record can
be wrong — a catalog changes, a record was seeded by hand — and re-deriving
costs one extra parse on the failure instead of a test on every success.

A body no registered dialect can read is a `CatalogUnreadableResponseError`,
which is the catalog's answer, not a crash.

## What `probe` answers, and what it leaves alone

One root fetch produces the record: the dialect that read it, the language
codes the rows declared, the first way in whose own link offers items, and the
catalog's search service. The source stores nothing — the caller keeps what
comes back, and `onCapabilitiesRefreshed` says which answers are worth
keeping. A caller that already holds a record passes it as `caps`, and the
request goes out on that record's own timeout and dialect: the answer is then
that record widened rather than a stranger's. The default is the caller who
holds none.

It resolves no kind itself. Which of your app's kinds a row is belongs to your
`ItemKindRegistry`, so the source takes a `kindsOf` reader from you: without
one `kinds` comes back empty and `kindsAreRecorded` false, and with one the
record widens as the catalog is browsed. Kinds and language codes both widen
over the rows the record already offers, never over every row in the response
— neither a kind the record declines nor the language of the row declaring it
may learn itself straight back in, or the language picker would offer a
language no listed row has. `kindsAreRecorded` is never derived here; only an
app that knows a catalog's whole list may set it.

A search service is resolved the cheap way first: a feed's own search link that
already carries `{searchTerms}` is read inline and costs no request. Only a
link that does not carries the cost of fetching an OpenSearch description. Any
failure answers with the record minus a template, never with an error.
`OpdsSearchTemplate` adopts only the path and query of whatever the description
names, under the catalog's own scheme and authority: a description may name any
host it likes, and one well-known catalog names a mobile host that appears in
none of its own feeds.

A record without a template means two different things, and `probe` tells them
apart rather than leaving both as null. A catalog that advertises no search
has none, and that record reaches `onCapabilitiesRefreshed`: it is worth
storing, and it says what the catalog published the day it was read. A catalog
that advertised a search this probe could not resolve — a description that
would not come, would not parse, or named a stranger's site — reaches it not
at all. The record still comes back for this session, but nothing says to keep
it, so the next open asks again. One unreachable moment is not a catalog
without a search box.

Neither record closes the question for good. A caller holding one with no
template may ask again — `probe(root, caps: stored)` — and a library that
published its OpenSearch description after the reader first opened it then
grows a search box. Handing the record over is what makes that ask safe: the
answer is the stored record widened, so its way in, its language token, its
kinds and its recorded timeout all survive.

## No format table lives here

A link's media type reaches your app exactly as the catalog wrote it. This
facet ships no `isEpub`, no `isPdf`, no `isAudiobook` and no preference between
offers — those are a format table, and a framework that shipped one would have
decided what your app may hold. Your `ItemKind` registry answers that; see
[item-contract.md](item-contract.md).

What the facet does keep is protocol rather than format: the link-relation
ladder, the `kind=acquisition` and `kind=navigation` media-type markers, the
`http`/`https`/`data` openable-scheme guard on every href, and the subject
rule below.

`OpdsSubjectVocabulary` decides whether a `<category>` names what an item is
about or how a library shelves it, matched on the scheme's last path segment so
a bare `LCC` and a full `http://purl.org/dc/terms/LCC` answer the same. Two
vocabularies are shelving apparatus; everything else, including no scheme at
all, is a subject. The answer reaches `CatalogSubject.isSubject` already
decided, which is how the shared model stays free of library cataloguing.

`OpdsLanguageNames` is the other table: 36 English language names and their ISO
639-1 codes, used to read a language out of a title parenthetical and to
recognise a `<dc:language>` value. Both tables are dialect data — facts about
how this protocol's catalogues are written — rather than rules about items.

## Cost

One source holds a five-minute cache of parsed feeds, bounded at 32 addresses,
and joins a second request for an address already in flight rather than sending
it twice. Parsing happens on a background isolate. A feed fetch is tried three
times, under the timeout the record names.

`test/opds/opds_catalog_source_request_budget_test.dart` drives a scripted walk
over recorded responses through a variable typed `CatalogSource` and compares
the whole list of addresses that left the process, in order — so an extra
request is reported by name rather than as an off-by-one.
