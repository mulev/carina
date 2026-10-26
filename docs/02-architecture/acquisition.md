# Acquisition

Carina brings a file into a collection: it copies it, hashes it, runs your
processor over it off the main thread, checks whether you already have it, and
hands you a draft to store. It never parses a file format, and it never decides
whether you are allowed to add one.

```dart
import 'package:carina/acquisition.dart';
```

| Entry point | What it is |
|---|---|
| `ItemProcessor` / `ProcessingRequest` / `ProcessingOutcome` | The seam your format code plugs into |
| `ItemProcessorRegistry` / `KindProcessors` | One processor pair per kind you declare |
| `ItemProcessingRunner` / `hashFileStreamed` | Copy, hash, process — on a pooled isolate |
| `IsolateWorkerPool<J, R>` / `JobHandle<R>` | The bounded pool underneath it |
| `ItemFingerprint` / `DuplicateScan<T>` / `DuplicateMatch<T>` | Recognising a file you already have |
| `ItemImportPipeline<T>` / `ImportDraft` / `AdmissionCheck` | The four steps in order |

The outcome type is `ItemImportResult<T>` from
[`items.dart`](item-contract.md#import-results), where it lives with the item
contract it is generic over.

## The processor seam

An app registers one processor per `ItemKind`. Carina has already copied the
file into the store directory and hashed it by the time yours runs, so a
processor receives paths and a digest and returns what it could read:

```dart
// Top-level, not a closure — see below.
Future<ProcessingOutcome> readEpub(ProcessingRequest request) async {
  final absolute = '${request.documentsPath}/${request.storedPath}';
  final metadata = await MyEpubReader(absolute).read();
  return ProcessedMetadata(
    title: metadata.title,
    subtitle: metadata.author,
    cover: CoverSource.file(metadata.coverPath),
    externalId: metadata.identifier,
    extra: {'pageCount': metadata.pages},
  );
}

const processors = ItemProcessorRegistry({
  epubKind: (background: readEpub, rootIsolate: null),
});
```

An EPUB parser, a plant-photo classifier and a lesson-manifest reader differ
only in that function's body. That is the whole reason the seam exists: the
donor had a `switch` over file extensions inside its isolate entry point, and
every format carina would have had to know about lived in it.

A kind with no registered processor is not an error. The file is still copied
and hashed, and the item carries what its file name says.

**A processor must be a top-level or static function.** It is sent to a worker
isolate, and a closure cannot cross that boundary. The same goes for what it
returns: `ProcessedMetadata` carries strings, a `CoverSource` and a plain map,
all of which copy cleanly.

### The root-isolate escape

Some parsers are platform-channel bound and simply cannot run off the root
isolate. Returning `NeedsRootIsolate` hands back to carina, which runs the
kind's `rootIsolate` continuation in place:

```dart
Future<ProcessingOutcome> readPdfBackground(ProcessingRequest request) async =>
    const NeedsRootIsolate(note: 'PDF metadata needs the platform channel');

Future<ProcessingOutcome> readPdfOnRoot(ProcessingRequest request) async =>
    ProcessedMetadata(title: await MyPdfPlugin().titleOf(request.storedPath));

const processors = ItemProcessorRegistry({
  pdfKind: (background: readPdfBackground, rootIsolate: readPdfOnRoot),
});
```

This is how a plugin-bound parser stays out of carina entirely. `partial`
carries whatever the background pass did manage to read, and `note` is for
detail the worker could not log — an isolate's logs reach the local console
only, so carina logs it for you on the root isolate. With no continuation
registered, the `NeedsRootIsolate` surfaces to the caller with its `partial`
intact.

### Why a pool and not `compute`

`compute` spawns one isolate per call. A folder scan imports a directory at a
time, so that is one isolate per file. `ItemProcessingRunner` submits to an
`IsolateWorkerPool` of `poolSize` long-lived workers instead, routing each job
to the least busy one. The pool spawns on the first job that needs it, so a
collection whose kinds have no processors never spawns an isolate at all.

Two `process` calls with the same id share one future, which is what the
donor's active-processing map bought. The id is free again the moment that
future completes, however it completed.

## Admission: carina ships no policy

```dart
typedef AdmissionCheck =
    Future<({bool admitted, String? reason})> Function(int count);
```

The predicate is yours. A subscription, a storage quota, an offline rule — all
of them are app rules, and none of them belong in a framework. Carina's
default admits everything.

It runs **before** any work, so a refused acquisition never downloads bytes and
never copies a file. The donor ran its check after the import had already
completed and then deleted the file again; that ordering was an artefact of its
limit being checkable only after the fact, not a design.

Nothing in `lib/src/acquisition/` names a limit, a count, a tier or a product.
`ItemImportRefused` carries your own already-localized sentence and nothing
else.

## Recognising a file you already have

`DuplicateScan` runs three passes in order and stops at the first hit:

1. **Content hash** — the SHA-256 carina computed. Definitive.
2. **External identifier** — whatever your processor read out of the content.
   Definitive.
3. **Title similarity** — scored against the collection, banded into `high` and
   `low` by the thresholds in `StringSimilarityConfig`.

A scored guess must never override a hash match, which is why the order is
fixed and the later passes do not run.

```dart
final duplicates = DuplicateScan<Book>(
  loadExisting: store.all,
  fingerprintOf: (book) => ItemFingerprint(contentHash: book.fileHash),
  // compareTitles: false where two items may legitimately share a title.
);
```

Carina has no table of its own, so the scan takes one `loadExisting` callback
and does all three passes in memory over the one list. That is linear per
import, which is free at a few thousand items; the donor's own similarity path
already loaded the whole library for exactly this reason. An app past that
scale supplies a `loadExisting` that pre-filters.

The similarity pass skips candidates whose titles are too far apart in length
to clear the threshold. The bound is derived from the threshold rather than
written down, because a debug panel moves that threshold at runtime.

## The pipeline

```dart
final pipeline = ItemImportPipeline<Book>(
  runner: ItemProcessingRunner(
    registry: processors,
    documentsPath: (await getApplicationDocumentsDirectory()).path,
  ),
  duplicates: duplicates,
  persist: (draft) async {
    final book = Book.fromDraft(draft);   // your model, your columns
    await store.add(book);
    return book;
  },
  admission: myAdmissionCheck,            // optional
);
```

Admit, process, scan, persist. `ImportDraft` carries exactly what carina
knows — `storedPath`, `fileName`, `extension`, `kind`, `fingerprint`, `title`,
`subtitle`, `cover`, `extra` — and your `persist` callback turns it into your
own typed model. Carina never builds a row and never names a column. A
processor that read no title leaves the file name without its extension as the
title, which is the donor's fallback.

### The call site

This is the shape that replaces a workflow class. Pick a file with your own
picker — carina ships none, because a picker is one call plus the app's own
format list — then:

```dart
final result = await pipeline.importFile(path, kind);

switch (result) {
  case ItemImportSuccess(:final item):
    openItem(item);
  case ItemImportDuplicate(:final existingItem, :final confidence):
    // Ask the user, then either:
    //   await pipeline.finalizePending(result);  // add it anyway
    //   await pipeline.cancelPending(result);    // delete the copy
  case ItemImportRefused(:final reason):
    showMessage(reason);
  case ItemImportFailure(:final error):
    showError(error);
}
```

The duplicate result is the handle: `finalizePending` stores the draft that was
held back, and `cancelPending` deletes the copy. A duplicate left unresolved
when the app dies leaves its copy on disk — the pending drafts are in memory,
not on disk.

`importPrepared` is the same seam with the file already stored and read. Any
path that prepared its own copy enters there, past the admission gate its own
caller ran.

## What carina refuses to carry

- **File formats.** No format list, no magic-byte table, no parser. Your kinds
  declare extensions and MIME types; your processors read the contents.
- **A file picker.** One `pickFiles` call plus an app-owned format list is not
  a framework component. `importFile` takes the path you already have.
- **Limit rules.** See admission, above.
