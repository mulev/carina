// The 19a integration flow: a kind with a real top-level processor, a file
// acquired end to end through the pool and into a real store, then the same
// file acquired again and resolved as a duplicate. Nothing is stubbed but the
// documents directory.
import 'dart:convert';
import 'dart:io';

import 'package:carina/acquisition.dart';
import 'package:carina/items.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/stored_item.dart';
import '../helpers/test_item.dart';

/// Reads the title and subtitle out of the stored file, on a worker isolate.
Future<ProcessingOutcome> fixtureProcessor(ProcessingRequest request) async {
  final text = await File(
    '${request.documentsPath}/${request.storedPath}',
  ).readAsString();
  final lines = const LineSplitter().convert(text);
  return ProcessedMetadata(
    title: lines.first.trim(),
    subtitle: lines.length > 1 ? lines[1].trim() : null,
    extra: {'lineCount': lines.length},
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    CarinaLogger.enableTestMode();
  });
  tearDownAll(CarinaLogger.disableTestMode);

  late Directory tempDir;
  late String documentsPath;
  late SqfliteItemStore<StoredItem> store;
  late ItemProcessingRunner runner;
  late ItemImportPipeline<StoredItem> pipeline;
  var nextId = 0;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('carina_flow_');
    documentsPath = '${tempDir.path}/documents';
    Directory(documentsPath).createSync();
    nextId = 0;

    store = SqfliteItemStore(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
      schema: storedItemSchema(),
      codec: const StoredItemCodec(ItemKindRegistry([testItemKind])),
    );
    runner = ItemProcessingRunner(
      registry: const ItemProcessorRegistry({
        testItemKind: (background: fixtureProcessor, rootIsolate: null),
      }),
      documentsPath: documentsPath,
      poolSize: 1,
    );
    pipeline = ItemImportPipeline(
      runner: runner,
      duplicates: DuplicateScan(
        loadExisting: store.all,
        fingerprintOf: (item) => ItemFingerprint(contentHash: item.fileHash),
      ),
      persist: (draft) async {
        nextId += 1;
        final item = storedItem(
          id: 'item-$nextId',
          title: draft.title ?? draft.fileName,
          subtitle: draft.subtitle,
          fileHash: draft.fingerprint.contentHash,
          author: draft.subtitle,
        );
        await store.add(item);
        return item;
      },
    );
  });

  tearDown(() async {
    await runner.dispose();
    await store.close();
    tempDir.deleteSync(recursive: true);
  });

  String writeFixture(String name) {
    final path = '${tempDir.path}/$name';
    File(path).writeAsStringSync('Frankenstein\nMary Shelley\n');
    return path;
  }

  test('a file is acquired end to end and lands in the store', () async {
    final source = writeFixture('book.txt');

    final result = await pipeline.importFile(source, testItemKind);

    expect(result, isA<ItemImportSuccess<StoredItem>>());
    final stored = (result as ItemImportSuccess<StoredItem>).item;
    expect(stored.title, 'Frankenstein');
    expect(stored.subtitle, 'Mary Shelley');
    expect(stored.fileHash, isNotNull);
    expect(await store.count(), 1);
    expect(
      Directory('$documentsPath/items').listSync(), hasLength(1),
    );
  });

  test('the same file again is a duplicate the store never sees', () async {
    final source = writeFixture('book.txt');
    await pipeline.importFile(source, testItemKind);

    final second = await pipeline.importFile(source, testItemKind);

    expect(
      second,
      isA<ItemImportDuplicate<StoredItem>>().having(
        (d) => d.confidence,
        'confidence',
        DuplicateConfidence.definitive,
      ),
    );
    expect(await store.count(), 1);
    expect(Directory('$documentsPath/items').listSync(), hasLength(2));

    await pipeline.cancelPending(second as ItemImportDuplicate<StoredItem>);

    expect(Directory('$documentsPath/items').listSync(), hasLength(1));
    expect(await store.count(), 1);
  });

  test('the user may add the duplicate anyway', () async {
    final source = writeFixture('book.txt');
    await pipeline.importFile(source, testItemKind);
    final duplicate =
        await pipeline.importFile(source, testItemKind)
            as ItemImportDuplicate<StoredItem>;

    final kept = await pipeline.finalizePending(duplicate);

    expect(kept, isA<ItemImportSuccess<StoredItem>>());
    expect(await store.count(), 2);
    expect(Directory('$documentsPath/items').listSync(), hasLength(2));
  });

  test('an admission refusal acquires nothing', () async {
    final source = writeFixture('book.txt');
    final gated = ItemImportPipeline<StoredItem>(
      runner: runner,
      duplicates: DuplicateScan(
        loadExisting: store.all,
        fingerprintOf: (item) => ItemFingerprint(contentHash: item.fileHash),
      ),
      persist: (draft) async => throw StateError('must not be called'),
      admission: (count) async => (admitted: false, reason: 'Not right now'),
    );

    final result = await gated.importFile(source, testItemKind);

    expect(result, isA<ItemImportRefused<StoredItem>>());
    expect(await store.count(), 0);
    expect(Directory('$documentsPath/items').existsSync(), isFalse);
  });
}
