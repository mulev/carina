// New, written TDD-first. The donor's coordinator cases that assert EPUB, PDF
// and audiobook metadata extraction do not port — carina performs none of it —
// and its limit case does not port either: the premium gate is an admission
// predicate here, with no entitlement anywhere in the fixture.
import 'dart:io';

import 'package:carina/acquisition.dart';
import 'package:carina/items.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_item.dart';

const _epub = ItemKind(id: 'epub', displayName: 'EPUB');

/// A runner that reports what the test told it to, without isolates or disk.
class _StubRunner implements ItemProcessingRunner {
  _StubRunner({required this.documentsPath});

  @override
  final String documentsPath;

  ProcessingOutcome outcome = const ProcessedMetadata();
  String? storedPath = 'items/1_book.epub';
  String? contentHash = 'hash-1';
  final calls = <String>[];
  final ids = <String>[];

  @override
  Future<ProcessedFile> process(String id, String sourcePath, ItemKind kind) {
    calls.add(sourcePath);
    ids.add(id);
    return Future.value((
      outcome: outcome,
      storedPath: storedPath,
      contentHash: contentHash,
    ));
  }

  @override
  ItemProcessorRegistry get registry => const ItemProcessorRegistry({});

  @override
  String get storeDirName => 'items';

  @override
  int get poolSize => 1;

  @override
  List<String> get inFlightIds => const [];

  @override
  bool isProcessing(String id) => false;

  @override
  Future<ProcessedFile>? inFlight(String id) => null;

  @override
  Future<void> dispose() async {}
}

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  late Directory tempDir;
  late _StubRunner runner;
  late List<ImportDraft> persisted;
  late List<TestItem> existing;

  ItemImportPipeline<TestItem> pipelineWith({
    AdmissionCheck? admission,
    Map<String, ItemFingerprint> fingerprints = const {},
    Future<TestItem> Function(ImportDraft draft)? persist,
  }) => ItemImportPipeline(
    runner: runner,
    duplicates: DuplicateScan(
      loadExisting: () async => existing,
      fingerprintOf: (item) => fingerprints[item.id] ?? ItemFingerprint.none,
    ),
    persist:
        persist ??
        (draft) async {
          persisted.add(draft);
          return testItem(id: 'new', title: draft.title ?? '');
        },
    admission: admission,
  );

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('carina_pipeline_');
    runner = _StubRunner(documentsPath: tempDir.path);
    persisted = [];
    existing = [];
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  test('an admitted verdict carries no reason', () {
    const verdict = AdmissionVerdict(admitted: true);

    expect(verdict.reason, isNull);
  });

  test('a refused admission does no work at all', () async {
    final pipeline = pipelineWith(
      admission: (count) async =>
          const AdmissionVerdict(admitted: false, reason: 'Not right now'),
    );

    final result = await pipeline.importFile('/tmp/book.epub', _epub);

    expect(
      result,
      isA<ItemImportRefused<TestItem>>().having(
        (r) => r.reason,
        'reason',
        'Not right now',
      ),
    );
    expect(runner.calls, isEmpty);
    expect(persisted, isEmpty);
  });

  test('the admission check is asked about one item', () async {
    final counts = <int>[];
    final pipeline = pipelineWith(
      admission: (count) async {
        counts.add(count);
        return const AdmissionVerdict(admitted: true);
      },
    );

    await pipeline.importFile('/tmp/book.epub', _epub);

    expect(counts, [1]);
  });

  test('no admission check admits everything', () async {
    final pipeline = pipelineWith();

    final result = await pipeline.importFile('/tmp/book.epub', _epub);

    expect(result, isA<ItemImportSuccess<TestItem>>());
  });

  test('a clean import persists once and reports the stored item', () async {
    runner.outcome = const ProcessedMetadata(
      title: 'Frankenstein',
      subtitle: 'Mary Shelley',
      cover: CoverSource.file('/covers/1.jpg'),
      externalId: 'urn:isbn:1',
      extra: {'pageCount': 280},
    );
    final pipeline = pipelineWith();

    final result = await pipeline.importFile('/tmp/book.epub', _epub);

    expect(result, isA<ItemImportSuccess<TestItem>>());
    expect(persisted, hasLength(1));
    final draft = persisted.single;
    expect(draft.storedPath, 'items/1_book.epub');
    expect(draft.fileName, 'book.epub');
    expect(draft.extension, '.epub');
    expect(draft.kind, same(_epub));
    expect(draft.title, 'Frankenstein');
    expect(draft.subtitle, 'Mary Shelley');
    expect(draft.cover, isA<FileCover>());
    expect(draft.extra?['pageCount'], 280);
    expect(draft.fingerprint.contentHash, 'hash-1');
    expect(draft.fingerprint.externalId, 'urn:isbn:1');
  });

  test('a defaulted id is a millisecond stamp keyed to its source', () async {
    final pipeline = pipelineWith();

    await pipeline.importFile('/tmp/first.epub', _epub);
    await pipeline.importFile('/tmp/second.epub', _epub);

    expect(runner.ids.first, matches(RegExp(r'^\d{13}_/tmp/first\.epub$')));
    expect(runner.ids.last, matches(RegExp(r'^\d{13}_/tmp/second\.epub$')));
    expect(runner.ids.first, isNot(runner.ids.last));
  });

  test('a null title falls back to the file name without extension', () async {
    final pipeline = pipelineWith();

    await pipeline.importFile('/tmp/Frankenstein.epub', _epub);

    expect(persisted.single.title, 'Frankenstein');
  });

  test('a hand-back the runner could not finish keeps its partial', () async {
    runner.outcome = const NeedsRootIsolate(
      partial: ProcessedMetadata(title: 'Partial title'),
    );
    final pipeline = pipelineWith();

    final result = await pipeline.importFile('/tmp/book.epub', _epub);

    expect(result, isA<ItemImportSuccess<TestItem>>());
    expect(persisted.single.title, 'Partial title');
  });

  test('a hash match reports a duplicate and persists nothing', () async {
    final stored = testItem(id: 'stored', title: 'Frankenstein');
    existing = [stored];
    final pipeline = pipelineWith(
      fingerprints: {'stored': const ItemFingerprint(contentHash: 'hash-1')},
    );

    final result = await pipeline.importFile('/tmp/book.epub', _epub);

    expect(
      result,
      isA<ItemImportDuplicate<TestItem>>()
          .having((d) => d.existingItem, 'existingItem', same(stored))
          .having(
            (d) => d.confidence,
            'confidence',
            DuplicateConfidence.definitive,
          )
          .having((d) => d.copiedFilePath, 'copiedFilePath', runner.storedPath),
    );
    expect(persisted, isEmpty);
  });

  test('finalizePending adds the item the user kept anyway', () async {
    existing = [testItem(id: 'stored', title: 'Frankenstein')];
    final pipeline = pipelineWith(
      fingerprints: {'stored': const ItemFingerprint(contentHash: 'hash-1')},
    );
    final duplicate =
        await pipeline.importFile('/tmp/book.epub', _epub)
            as ItemImportDuplicate<TestItem>;

    final result = await pipeline.finalizePending(duplicate);

    expect(result, isA<ItemImportSuccess<TestItem>>());
    expect(persisted, hasLength(1));
    expect(persisted.single.storedPath, duplicate.copiedFilePath);
  });

  test('finalizing an unknown duplicate fails rather than guesses', () async {
    final pipeline = pipelineWith();

    final result = await pipeline.finalizePending(
      ItemImportDuplicate(
        existingItem: testItem(),
        copiedFilePath: 'items/never-seen.epub',
      ),
    );

    expect(result, isA<ItemImportFailure<TestItem>>());
    expect(persisted, isEmpty);
  });

  test('cancelPending deletes the copy the user rejected', () async {
    Directory('${tempDir.path}/items').createSync();
    final copy = File('${tempDir.path}/items/1_book.epub')
      ..writeAsStringSync('bytes');
    existing = [testItem(id: 'stored', title: 'Frankenstein')];
    final pipeline = pipelineWith(
      fingerprints: {'stored': const ItemFingerprint(contentHash: 'hash-1')},
    );
    final duplicate =
        await pipeline.importFile('/tmp/book.epub', _epub)
            as ItemImportDuplicate<TestItem>;

    await pipeline.cancelPending(duplicate);

    expect(copy.existsSync(), isFalse);
    expect(
      await pipeline.finalizePending(duplicate),
      isA<ItemImportFailure<TestItem>>(),
    );
  });

  test('cancelling a copy that is already gone is not an error', () async {
    final pipeline = pipelineWith();

    await expectLater(
      pipeline.cancelPending(
        ItemImportDuplicate(
          existingItem: testItem(),
          copiedFilePath: 'items/absent.epub',
        ),
      ),
      completes,
    );
  });

  test('a failed processing reports the error and stores nothing', () async {
    runner
      ..outcome = const ProcessingFailed('unreadable archive')
      ..storedPath = null
      ..contentHash = null;
    final pipeline = pipelineWith();

    final result = await pipeline.importFile('/tmp/book.epub', _epub);

    expect(
      result,
      isA<ItemImportFailure<TestItem>>().having(
        (f) => f.error,
        'error',
        'unreadable archive',
      ),
    );
    expect(persisted, isEmpty);
  });

  test('a persist that throws is reported as a failure', () async {
    final pipeline = pipelineWith(
      persist: (draft) async => throw StateError('database closed'),
    );

    final result = await pipeline.importFile('/tmp/book.epub', _epub);

    expect(
      result,
      isA<ItemImportFailure<TestItem>>().having(
        (f) => f.error,
        'error',
        contains('database closed'),
      ),
    );
  });

  test('importPrepared enters the same duplicate seam', () async {
    final stored = testItem(id: 'stored', title: 'Frankenstein');
    existing = [stored];
    final pipeline = pipelineWith(
      fingerprints: {'stored': const ItemFingerprint(externalId: 'urn:1')},
    );

    final result = await pipeline.importPrepared(
      const ImportDraft(
        storedPath: 'items/2_book.epub',
        fileName: 'book.epub',
        extension: '.epub',
        kind: _epub,
        fingerprint: ItemFingerprint(externalId: 'urn:1'),
        title: 'Frankenstein',
      ),
    );

    expect(result, isA<ItemImportDuplicate<TestItem>>());
    expect(runner.calls, isEmpty);
    expect(persisted, isEmpty);
  });

  test('importPrepared persists a file the caller already made', () async {
    final pipeline = pipelineWith();

    final result = await pipeline.importPrepared(
      const ImportDraft(
        storedPath: 'items/2_book.epub',
        fileName: 'book.epub',
        extension: '.epub',
        kind: _epub,
        fingerprint: ItemFingerprint(contentHash: 'hash-2'),
        title: 'Frankenstein',
      ),
    );

    expect(result, isA<ItemImportSuccess<TestItem>>());
    expect(persisted.single.storedPath, 'items/2_book.epub');
  });
}
