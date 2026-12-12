// New, written TDD-first. fablum's book_processing_service_test.dart (15
// cases) drove a static `instance` singleton carina replaces with an injected
// runner, so its observable surface — in-flight ids, one shared future per id,
// cleanup on success and on failure, id reuse after completion — is re-covered
// here against the injected form.
import 'dart:io';

import 'package:carina/acquisition.dart';
import 'package:carina/items.dart';
import 'package:carina/utils.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

const _epub = ItemKind(id: 'epub', displayName: 'EPUB');
const _plant = ItemKind(id: 'plant', displayName: 'Plant');

/// Reads a title out of the stored file, as a real processor would.
Future<ProcessingOutcome> titleFromFileProcessor(
  ProcessingRequest request,
) async {
  final contents = await File(
    '${request.documentsPath}/${request.storedPath}',
  ).readAsString();
  return ProcessedMetadata(title: contents.trim(), externalId: 'urn:read');
}

/// Throws, the way a parser hitting a corrupt file does.
Future<ProcessingOutcome> throwingProcessor(ProcessingRequest request) async =>
    throw const FileSystemException('corrupt archive');

/// Reports a failure instead of throwing.
Future<ProcessingOutcome> failingProcessor(ProcessingRequest request) async =>
    const ProcessingFailed('unreadable');

/// Hands back to the root isolate with what it managed to read.
Future<ProcessingOutcome> rootBoundProcessor(ProcessingRequest request) async =>
    const NeedsRootIsolate(
      partial: ProcessedMetadata(title: 'partial title'),
      note: 'cover extraction failed',
    );

/// The continuation a plugin-bound kind registers for the root isolate.
Future<ProcessingOutcome> rootContinuation(ProcessingRequest request) async =>
    const ProcessedMetadata(title: 'root title', externalId: 'urn:root');

/// Sleeps long enough for a second call with the same id to arrive.
Future<ProcessingOutcome> slowProcessor(ProcessingRequest request) async {
  await Future<void>.delayed(const Duration(milliseconds: 120));
  return const ProcessedMetadata(title: 'slow');
}

class _RecordingSink implements CarinaLogSink {
  final records = <String>[];

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => records.add('$level $message');
}

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  late Directory tempDir;
  late String documentsPath;
  final runners = <ItemProcessingRunner>[];

  ItemProcessingRunner runnerWith(Map<ItemKind, KindProcessors> processors) {
    final runner = ItemProcessingRunner(
      registry: ItemProcessorRegistry(processors),
      documentsPath: documentsPath,
      poolSize: 1,
    );
    runners.add(runner);
    return runner;
  }

  String writeSource(String name, String contents) {
    final path = '${tempDir.path}/$name';
    File(path).writeAsStringSync(contents);
    return path;
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('carina_runner_');
    documentsPath = '${tempDir.path}/documents';
    Directory(documentsPath).createSync();
  });

  tearDown(() async {
    for (final runner in runners) {
      await runner.dispose();
    }
    runners.clear();
    tempDir.deleteSync(recursive: true);
  });

  test(
    'copies the incoming file into the store and leaves the original',
    () async {
      final source = writeSource('book.epub', 'Frankenstein');
      final runner = runnerWith({
        _epub: KindProcessors(background: titleFromFileProcessor),
      });

      final processed = await runner.process('1', source, _epub);

      expect(processed.storedPath, startsWith('items/'));
      expect(processed.storedPath, endsWith('_book.epub'));
      expect(
        File('$documentsPath/${processed.storedPath}').existsSync(),
        isTrue,
      );
      expect(File(source).existsSync(), isTrue);
    },
  );

  test('the stored copy is hashed with SHA-256', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });

    final processed = await runner.process('1', source, _epub);

    expect(
      processed.contentHash,
      sha256.convert(File(source).readAsBytesSync()).toString(),
    );
  });

  test('the processor reads the stored copy and reports metadata', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });

    final processed = await runner.process('1', source, _epub);

    expect(
      processed.outcome,
      isA<ProcessedMetadata>()
          .having((m) => m.title, 'title', 'Frankenstein')
          .having((m) => m.externalId, 'externalId', 'urn:read'),
    );
  });

  test('a kind with no registered processor still stores the file', () async {
    final source = writeSource('fern.jpg', 'a photo');
    final runner = runnerWith(const {});

    final processed = await runner.process('1', source, _plant);

    expect(processed.storedPath, isNotNull);
    expect(processed.contentHash, isNotNull);
    expect(
      processed.outcome,
      isA<ProcessedMetadata>()
          .having((m) => m.title, 'title', isNull)
          .having((m) => m.cover, 'cover', isNull),
    );
  });

  test('a processor that throws leaves no copy behind', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: throwingProcessor),
    });

    final processed = await runner.process('1', source, _epub);

    expect(processed.outcome, isA<ProcessingFailed>());
    expect(processed.storedPath, isNull);
    expect(processed.contentHash, isNull);
    expect(Directory('$documentsPath/items').listSync(), isEmpty);
    expect(File(source).existsSync(), isTrue);
  });

  test('a processor that reports failure leaves no copy behind', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: failingProcessor),
    });

    final processed = await runner.process('1', source, _epub);

    expect(
      processed.outcome,
      isA<ProcessingFailed>().having((f) => f.error, 'error', 'unreadable'),
    );
    expect(Directory('$documentsPath/items').listSync(), isEmpty);
  });

  test('a root-isolate hand-back runs the registered continuation', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(
        background: rootBoundProcessor,
        rootIsolate: rootContinuation,
      ),
    });

    final processed = await runner.process('1', source, _epub);

    expect(
      processed.outcome,
      isA<ProcessedMetadata>().having((m) => m.title, 'title', 'root title'),
    );
    expect(File('$documentsPath/${processed.storedPath}').existsSync(), isTrue);
  });

  test(
    'with no continuation the hand-back surfaces with its partial',
    () async {
      final source = writeSource('book.epub', 'Frankenstein');
      final runner = runnerWith({
        _epub: KindProcessors(background: rootBoundProcessor),
      });

      final processed = await runner.process('1', source, _epub);

      expect(
        processed.outcome,
        isA<NeedsRootIsolate>().having(
          (o) => o.partial?.title,
          'partial title',
          'partial title',
        ),
      );
      expect(processed.storedPath, isNotNull);
    },
  );

  test('the note the worker could not log reaches the sink', () async {
    final sink = _RecordingSink();
    CarinaLogger.sink = sink;
    // Forwarding is off in debug mode and in test mode, which is how every
    // other suite keeps the console quiet. This case is about the seam, so it
    // opens it for its own duration.
    CarinaLogger.debugModeOverride = false;
    CarinaLogger.disableTestMode();
    addTearDown(() {
      CarinaLogger.sink = const NoOpCarinaLogSink();
      CarinaLogger.debugModeOverride = null;
      CarinaLogger.enableTestMode();
    });
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(
        background: rootBoundProcessor,
        rootIsolate: rootContinuation,
      ),
    });

    await runner.process('1', source, _epub);

    expect(sink.records, contains(contains('cover extraction failed')));
  });

  test('two calls with the same id share one future', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: slowProcessor),
    });

    final first = runner.process('1', source, _epub);
    final second = runner.process('1', source, _epub);

    expect(identical(first, second), isTrue);
    expect(runner.isProcessing('1'), isTrue);
    expect(runner.inFlightIds, ['1']);
    await first;
    expect(runner.isProcessing('1'), isFalse);
    expect(runner.inFlightIds, isEmpty);
  });

  test('the run behind an id is awaitable until it ends', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: slowProcessor),
    });

    final started = runner.process('1', source, _epub);
    final watched = runner.inFlight('1');

    expect(identical(watched, started), isTrue);
    await watched;
    expect(runner.inFlight('1'), isNull);
  });

  test('an id is reusable once its processing finished', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });

    final first = await runner.process('1', source, _epub);
    final second = await runner.process('1', source, _epub);

    expect(second.storedPath, isNot(first.storedPath));
    expect(runner.inFlightIds, isEmpty);
  });

  test('the stored name carries a 13-digit millisecond stamp', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });

    final processed = await runner.process('1', source, _epub);

    expect(processed.storedPath, matches(RegExp(r'^items/\d{13}_')));
  });

  test('the stored name never takes one the store already holds', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });
    // The millisecond this import lands in is taken, and so is every one for
    // the next fifth of a second, so the name has to be walked forward
    // instead of written over.
    final start = DateTime.now().millisecondsSinceEpoch;
    final taken = {
      for (var i = 0; i < 200; i++) 'items/${start + i}_book.epub',
    };
    Directory('$documentsPath/items').createSync();
    for (final path in taken) {
      File('$documentsPath/$path').writeAsStringSync('older import');
    }

    final processed = await runner.process('1', source, _epub);

    expect(processed.storedPath, matches(RegExp(r'^items/\d{13}_book\.epub$')));
    expect(taken, isNot(contains(processed.storedPath)));
  });

  test('concurrent imports of one file get distinct stored names', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });

    final processed = await Future.wait([
      for (var i = 0; i < 5; i++) runner.process('$i', source, _epub),
    ]);

    final names = processed.map((file) => file.storedPath).toSet();
    expect(names, hasLength(5));
    expect(names, everyElement(matches(RegExp(r'^items/\d{13}_book\.epub$'))));
  });

  test('a store it cannot write to fails rather than spins', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });
    final store = Directory('$documentsPath/items')..createSync();
    Process.runSync('chmod', ['500', store.path]);
    addTearDown(() => Process.runSync('chmod', ['700', store.path]));

    final processed = await runner.process('1', source, _epub);

    expect(processed.outcome, isA<ProcessingFailed>());
    expect(processed.storedPath, isNull);
  });

  test('a failed id leaves the in-flight set', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: throwingProcessor),
    });

    await runner.process('1', source, _epub);

    expect(runner.inFlightIds, isEmpty);
  });

  test('dispose rejects later submissions', () async {
    final source = writeSource('book.epub', 'Frankenstein');
    final runner = runnerWith({
      _epub: KindProcessors(background: titleFromFileProcessor),
    });
    await runner.process('1', source, _epub);

    await runner.dispose();

    expect(
      () => runner.process('2', source, _epub),
      throwsA(isA<StateError>()),
    );
  });
}
