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
| `ItemImportPipeline<T>` / `ImportDraft` / `AdmissionCheck` / `AdmissionVerdict` | The four steps in order |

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
  epubKind: KindProcessors(background: readEpub),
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
  pdfKind: KindProcessors(
    background: readPdfBackground,
    rootIsolate: readPdfOnRoot,
  ),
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

`inFlight(id)` hands that future back. A surface that read an id out of
`inFlightIds` — a collection drawing a placeholder per running import — awaits
it to clear that one placeholder the moment its run ends, instead of waiting
for its next whole-collection load. It answers null once the id is free, and
it never completes with an error: a processor that throws comes back as a
`ProcessingFailed` outcome.

### The stored name, and the id that goes with it

The copy is stored as `{millisecondsSinceEpoch}_{source basename}` — thirteen
digits, an underscore, then the file name as the user picked it. The width is
part of the contract rather than an implementation detail: a file whose
metadata carries no title is titled from the name of the copy, so the stamp is
read by whoever imported it. Milliseconds repeat, and `File.copy` overwrites,
so each name is claimed with an exclusive create and the stamp advances until
one wins. Two imports of the same file in the same millisecond therefore get
two names, concurrently as well as in sequence.

`importFile` called without an `id` defaults it to
`{millisecondsSinceEpoch}_{sourcePath}`. The path is in there because the id
is what joins two calls into one run: on the millisecond alone, two
concurrent imports of *different* files would join, and the second would be
handed the first's `storedPath` and `contentHash`. Pass your own id to group
a retry with the attempt it retries — that join is the one the id exists for.

## Admission: carina ships no policy

```dart
final class AdmissionVerdict {
  const AdmissionVerdict({required this.admitted, this.reason});

  final bool admitted;
  final String? reason;
}

typedef AdmissionCheck = Future<AdmissionVerdict> Function(int count);
```

A verdict that admits names no reason — `reason` is optional and read only
when `admitted` is false.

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

## Acquiring from a URL

`ItemDownloadService` probes a URL, agrees on a format, streams it to a temp
file and hands the path back. It is a consumer of Phase 7's `HttpService`, not
a second HTTP stack: redirects, the User-Agent and the deadline are decided
there, once.

What it will take is the app's call, passed in:

```dart
final downloads = ItemDownloadService(
  acceptance: DownloadAcceptance(
    extensions: {'.epub', '.pdf'},
    mimeTypes: {
      'application/epub+zip': '.epub',
      'application/pdf': '.pdf',
    },
    validateBytes: (extension, head) => myFormats.validate(extension, head),
  ),
);
```

The extension comes from the URL path first and the `content-type` second. A
type outside `extensions` is refused before a byte is transferred, an empty
file is deleted, and `validateBytes` sees the first eight bytes of the
finished file — the magic-byte check, with the table on the app's side.
A transient transport error is retried once; everything else is reported as a
failure rather than thrown, because a download is a user action and every way
it ends is a thing to show.

## Download state

`ItemDownloadManager` is the `ChangeNotifier` a collection listens to, so a
grid cell and a detail screen render the same progress for the same id.

```dart
final downloadManager = ItemDownloadManager<Book>(
  downloads: downloads,
  pipeline: pipeline,
  admission: myAdmissionCheck,   // optional, and checked before any bytes
);

await downloadManager.download(
  entry.id,
  entry.url,
  BookKinds.epub,
  onSuccess: (result) => resolve(result),
  onError: showError,
);
```

Progress is recorded per chunk and broadcast per whole percent — a progress
bar has a hundred visible states, and broadcasting every HTTP chunk rebuilt
the donor's grid for no visible change. A failed id keeps its progress frozen
and its error until `retry` or `dismiss`; `retry` re-runs the task that was
kept, and `cancel` trips a cooperative hook if the run registered one.

Two things the donor had are gone. It threaded a `BuildContext` through `run`
and `retry` so the import could show a sheet; carina's import reports a
duplicate instead, the manager holds no context, and the caller decides.
And it checked a purchased book limit *after* the import failed, then deleted
the file — here the admission predicate runs first, so a refused acquisition
never fetches anything. The temp file is deleted either way: the pipeline
copied what it kept into the store.

## Asking for permission to read files

```dart
final permission = await requestStoragePermission();
if (permission != StoragePermissionResult.granted) {
  showMessage(permission.message(context.carinaL10n)!);
  return;
}
```

Android 13 and later grants media access per type, so the request is for
photos there and for storage below it; iOS has one storage permission;
anywhere else the result is `unsupportedPlatform`. Carina renders nothing —
the donor called a toast from inside the handler, which made the granted path
untestable without a widget pump. The outcome carries its own wording, and
where it appears is yours. `permanentlyDenied` is the case to pair with
`openAppSettings()` from `permission_handler`.

## The duplicate sheet

`DuplicateItemSheet` turns a duplicate report into the user's answer, built on
`CarinaBottomSheet` and `CarinaButton`:

```dart
final resolved = await DuplicateItemSheet.resolve<Book>(
  context,
  duplicate: result,            // the ItemImportDuplicate you were handed
  pipeline: pipeline,
  onOpenExisting: () => openItem(result.existingItem),
);
```

It reports the duplicate back when the user opened what was already there,
an `ItemImportSuccess` when they added anyway, and null when they dismissed —
by which point the pending copy is deleted. That is the whole duplicate arm of
an import, which the donor had buried inside a workflow class under paywall
and toast code.

The body sentence follows the scan's confidence. `bodyOverride` replaces it
with the app's own: "you already have this in a better format" needs knowledge
of the format, which carina does not have. It never removes an action.

Six of carina's nine `acquisition*` ARB keys render here, three in
`StoragePermissionResult.message`. An app that wants other words replaces them
through `CarinaLocalizationsOverride` — see `docs/04-development/localization.md`.

## What carina refuses to carry

- **File formats.** No format list, no magic-byte table, no parser. Your kinds
  declare extensions and MIME types; your processors read the contents.
- **A file picker.** One `pickFiles` call plus an app-owned format list is not
  a framework component. `importFile` takes the path you already have.
- **Limit rules.** See admission, above.
