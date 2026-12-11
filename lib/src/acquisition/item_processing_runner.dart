import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../items/item_kind.dart';
import '../utils/carina_logger.dart';
import 'isolate_worker_pool.dart';
import 'item_processor.dart';

/// One unit of work crossing the isolate boundary.
///
/// Both halves are sendable on purpose: a top-level function reference and
/// plain strings. The kind is resolved on the sending side so nothing but its
/// id travels.
typedef ProcessingJob = ({ItemProcessor processor, ProcessingRequest request});

/// What the runner made of an incoming file.
///
/// [storedPath] and [contentHash] are null exactly when [outcome] is a
/// [ProcessingFailed] — the copy was deleted, so there is nothing to point at.
typedef ProcessedFile = ({
  ProcessingOutcome outcome,
  String? storedPath,
  String? contentHash,
});

/// SHA-256 of the file at [absolutePath], hex.
///
/// Computed over `openRead`'s chunk stream so a multi-hundred-megabyte file
/// never lands in memory at once. Exported because an app writing its own
/// prepared-import path needs the same digest the pipeline stores.
Future<String> hashFileStreamed(String absolutePath) async =>
    (await sha256.bind(File(absolutePath).openRead()).first).toString();

/// The worker loop [ItemProcessingRunner] runs in every pool isolate.
///
/// Top-level by necessity — an isolate entry point cannot be a closure.
void carinaProcessingWorker(SendPort mainToWorker) {
  final inbox = ReceivePort();
  mainToWorker.send(inbox.sendPort);

  inbox.listen((message) async {
    if (message is! List || message.length != 3) return;
    final jobId = message[0] as int;
    if (message[1] != 'job') return;
    final job = message[2] as ProcessingJob;
    try {
      mainToWorker.send([jobId, 'result', await job.processor(job.request)]);
    } on Object catch (error) {
      // Rendered here: an arbitrary exception object is not guaranteed to
      // survive the port, and a log raised in here reaches the local console
      // only.
      mainToWorker.send([jobId, 'error', error.toString()]);
    }
    mainToWorker.send([jobId, 'done', null]);
  });
}

/// Copies, hashes and processes an incoming file off the main thread.
///
/// Replaces the donor's `BookProcessingService`, whose in-flight map hung off
/// a static `instance`: this one is injected, so `isProcessing` is answerable
/// without a singleton reset between tests.
class ItemProcessingRunner {
  /// Processes through [registry]'s processors, storing files under
  /// [documentsPath]/[storeDirName].
  ///
  /// [poolSize] isolates are spawned on the first job that needs one; a kind
  /// with no registered processor never spawns any.
  ItemProcessingRunner({
    required this.registry,
    required this.documentsPath,
    this.storeDirName = 'items',
    this.poolSize = 2,
  });

  /// The processors the app registered.
  final ItemProcessorRegistry registry;

  /// The documents root every stored path is relative to.
  final String documentsPath;

  /// The directory under [documentsPath] acquired files are copied into.
  final String storeDirName;

  /// How many worker isolates the pool runs.
  final int poolSize;

  final Map<String, Future<ProcessedFile>> _inFlight = {};
  Future<IsolateWorkerPool<ProcessingJob, ProcessingOutcome>>? _pool;
  bool _disposed = false;

  /// The ids being processed right now.
  List<String> get inFlightIds => _inFlight.keys.toList(growable: false);

  /// Whether [id] is being processed right now.
  bool isProcessing(String id) => _inFlight.containsKey(id);

  /// The run processing [id], or null when nothing is.
  ///
  /// A surface that read [id] out of [inFlightIds] awaits this to learn when
  /// that one run ended, instead of waiting for its next whole-collection
  /// load. The future never completes with an error: [_run] turns every throw
  /// into a `ProcessingFailed` outcome.
  Future<ProcessedFile>? inFlight(String id) => _inFlight[id];

  /// Copies [sourcePath] into the store, hashes it, and runs [kind]'s
  /// processor over the copy.
  ///
  /// Two calls with the same [id] share one future, which is what the donor's
  /// active-processing map bought. The id is free again once the future
  /// completes, however it completed.
  Future<ProcessedFile> process(String id, String sourcePath, ItemKind kind) {
    if (_disposed) throw StateError('ItemProcessingRunner disposed');
    final existing = _inFlight[id];
    if (existing != null) return existing;
    final future = _trackedRun(id, sourcePath, kind);
    _inFlight[id] = future;
    return future;
  }

  /// Tears the pool down and rejects later calls to [process].
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    // A pool whose start threw has already torn itself down, and awaiting its
    // future here would rethrow that failure into the caller's teardown.
    IsolateWorkerPool<ProcessingJob, ProcessingOutcome>? pool;
    try {
      pool = await _pool;
    } on Object {
      pool = null;
    }
    await pool?.dispose();
  }

  Future<ProcessedFile> _trackedRun(
    String id,
    String sourcePath,
    ItemKind kind,
  ) async {
    try {
      return await _run(sourcePath, kind);
    } finally {
      _inFlight.remove(id);
    }
  }

  Future<ProcessedFile> _run(String sourcePath, ItemKind kind) async {
    String? absoluteCopy;
    try {
      final storeDir = Directory(p.join(documentsPath, storeDirName));
      if (!storeDir.existsSync()) await storeDir.create(recursive: true);

      final fileName = p.basename(sourcePath);
      // Milliseconds, matching the donor's stored name
      // (3eb75a2e: book_processing_isolate.dart:116): the name is the
      // user-visible fallback title for a file whose metadata carries none,
      // so its width is parity surface. A coarser stamp repeats inside one
      // import burst and File.copy overwrites, so the stamp advances until an
      // exclusive create wins the name. A plain existence check would leave
      // the gap between the check and the copy open — two imports of one file
      // in the same millisecond took the same name through it.
      var stamp = DateTime.now().millisecondsSinceEpoch;
      String storedName;
      while (true) {
        storedName = '${stamp}_$fileName';
        final claim = File(p.join(storeDir.path, storedName));
        try {
          claim.createSync(exclusive: true);
          absoluteCopy = claim.path;
          break;
        } on FileSystemException {
          if (!claim.existsSync()) rethrow;
          stamp++;
        }
      }
      final storedPath = p.join(storeDirName, storedName);
      await File(sourcePath).copy(absoluteCopy);

      final contentHash = await hashFileStreamed(absoluteCopy);
      final outcome = await _process(
        kind,
        ProcessingRequest(
          storedPath: storedPath,
          documentsPath: documentsPath,
          fileName: fileName,
          extension: p.extension(fileName).toLowerCase(),
          contentHash: contentHash,
          kindId: kind.id,
        ),
      );
      if (outcome is ProcessingFailed) {
        await _deleteQuietly(absoluteCopy);
        return (outcome: outcome, storedPath: null, contentHash: null);
      }
      return (
        outcome: outcome,
        storedPath: storedPath,
        contentHash: contentHash,
      );
    } on Object catch (error) {
      if (absoluteCopy != null) await _deleteQuietly(absoluteCopy);
      CarinaLogger.error(
        'Item processing failed',
        channel: 'Import',
        error: error,
      );
      return (
        outcome: ProcessingFailed(error.toString()),
        storedPath: null,
        contentHash: null,
      );
    }
  }

  Future<ProcessingOutcome> _process(
    ItemKind kind,
    ProcessingRequest request,
  ) async {
    final processors = registry.processorsFor(kind);
    if (processors == null) return const ProcessedMetadata();

    final pool = await (_pool ??= _startPool());
    final outcome = await pool.submit((
      processor: processors.background,
      request: request,
    )).first;
    if (outcome is! NeedsRootIsolate) return outcome;

    final note = outcome.note;
    if (note != null) {
      CarinaLogger.warning(note, channel: 'Import');
    }
    final continuation = processors.rootIsolate;
    return continuation == null ? outcome : continuation(request);
  }

  Future<IsolateWorkerPool<ProcessingJob, ProcessingOutcome>>
  _startPool() async {
    final pool = IsolateWorkerPool<ProcessingJob, ProcessingOutcome>(
      size: poolSize,
      entryPoint: carinaProcessingWorker,
    );
    try {
      await pool.start();
    } on Object {
      // Not cached: a worker that missed its handshake once — a cold device
      // under load — would otherwise fail every import for the life of the
      // process, with a pool that already killed itself.
      _pool = null;
      rethrow;
    }
    return pool;
  }

  Future<void> _deleteQuietly(String absolutePath) async {
    try {
      final file = File(absolutePath);
      if (file.existsSync()) await file.delete();
    } on Object catch (error) {
      CarinaLogger.warning(
        'Could not delete an unfinished copy',
        channel: 'Import',
        error: error,
      );
    }
  }
}
