import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../utils/carina_logger.dart';

const _logChannel = 'ISOLATE_POOL';

/// A worker isolate's entry point, which receives the port it answers on.
typedef WorkerEntryPoint = void Function(SendPort mainToWorker);

/// Spawns one worker isolate.
///
/// Injectable so a test can drive the spawn/handshake ordering: the race this
/// seam exists to cover is a worker answering before [Isolate.spawn]'s future
/// resolves, which no test can provoke through the real spawn.
typedef SpawnFn =
    Future<Isolate> Function(
      WorkerEntryPoint entryPoint,
      SendPort message, {
      bool paused,
    });

Future<Isolate> _isolateSpawn(
  WorkerEntryPoint entryPoint,
  SendPort message, {
  bool paused = false,
}) => Isolate.spawn<SendPort>(entryPoint, message, paused: paused);

/// A submitted job and the results it will produce.
class JobHandle<R> {
  /// Pairs [jobId] — what [IsolateWorkerPool.cancel] takes — with [stream].
  const JobHandle(this.jobId, this.stream);

  /// The pool-assigned id of this job.
  final int jobId;

  /// Everything the worker emits for it, closed when the worker is done.
  final Stream<R> stream;
}

/// Runs submitted jobs across a fixed set of long-lived isolates.
///
/// A bounded pool rather than one `compute` per job: `compute` spawns an
/// isolate per call, and a folder scan that imports a directory at a time
/// would spawn one per file.
class IsolateWorkerPool<J, R> {
  /// Spawns [size] workers running [entryPoint] on [start].
  ///
  /// [initialPayload] is sent to every worker right after its handshake, for
  /// state a worker needs once rather than per job.
  IsolateWorkerPool({
    required this.size,
    required this.entryPoint,
    this.initialPayload,
    this.handshakeTimeout = defaultHandshakeTimeout,
    SpawnFn? spawn,
  }) : _spawnPaused = false,
       _spawn = spawn ?? _isolateSpawn,
       assert(size > 0, 'pool size must be > 0');

  /// Spawns the isolates paused, so a test can prove [start] resumes them.
  @visibleForTesting
  IsolateWorkerPool.pausedForTesting({
    required this.size,
    required this.entryPoint,
    this.initialPayload,
  }) : _spawnPaused = true,
       handshakeTimeout = defaultHandshakeTimeout,
       _spawn = _isolateSpawn,
       assert(size > 0, 'pool size must be > 0');

  /// How many workers this pool runs.
  final int size;

  /// What each worker runs.
  final WorkerEntryPoint entryPoint;

  /// Sent to every worker after its handshake, or null to send nothing.
  final Object? initialPayload;

  /// How long a worker has to answer with its port before [start] gives up.
  static const Duration defaultHandshakeTimeout = Duration(seconds: 10);

  /// This pool's handshake deadline.
  final Duration handshakeTimeout;

  final bool _spawnPaused;
  final SpawnFn _spawn;

  final List<_Worker> _workers = [];
  final Map<int, StreamController<R>> _controllers = {};
  final Map<int, _Worker> _jobOwners = {};
  final List<Object?> _initEchoes = [];

  ReceivePort? _mainInbox;
  Completer<SendPort>? _pendingHandshake;
  int _nextJobId = 0;
  bool _started = false;
  bool _disposed = false;

  /// How many workers are up.
  int get workerCount => _workers.length;

  /// How many jobs each worker has taken, for routing assertions.
  List<int> get debugJobsHandledPerWorker =>
      _workers.map((w) => w.jobsHandled).toList(growable: false);

  /// What the workers echoed back of [initialPayload], for init assertions.
  List<Object?> get debugInitEchoes => List.unmodifiable(_initEchoes);

  /// Spawns the workers and waits for every handshake. Idempotent.
  ///
  /// Workers are onboarded one at a time and each completer is registered
  /// *before* its isolate is spawned, because a worker can send its port
  /// before `spawn`'s future resolves and a port with nowhere to land is a
  /// pool that never starts.
  ///
  /// Throws [TimeoutException] when a worker does not answer within
  /// [handshakeTimeout], rather than hanging the caller's startup on an
  /// isolate that died on the way up. A pool that throws here has torn itself
  /// down — every isolate killed, the inbox closed — and can be started
  /// again, which is what lets a caller retry rather than hold a wedged pool
  /// for the life of the process.
  Future<void> start() async {
    if (_started) return;
    _started = true;

    final inbox = ReceivePort();
    _mainInbox = inbox;
    inbox.listen(_onMessage);

    for (var i = 0; i < size; i++) {
      final handshake = Completer<SendPort>();
      _pendingHandshake = handshake;

      final isolate = await _spawn(
        entryPoint,
        inbox.sendPort,
        paused: _spawnPaused,
      );
      final pauseCapability = isolate.pauseCapability;
      if (pauseCapability != null) {
        isolate.resume(pauseCapability);
      }

      final SendPort sendPort;
      try {
        sendPort = await handshake.future.timeout(
          handshakeTimeout,
          onTimeout: () => throw TimeoutException(
            'carina: worker $i never sent its port',
            handshakeTimeout,
          ),
        );
      } on Object {
        // The silent one is only reachable through this local: it was never
        // registered, so dispose() could not kill it.
        isolate.kill(priority: Isolate.immediate);
        _abandonStart();
        rethrow;
      }
      _workers.add(_Worker(isolate, sendPort));
      if (initialPayload != null) {
        sendPort.send(['init', initialPayload]);
      }
    }
    _pendingHandshake = null;
  }

  /// Undoes a partial [start] so the pool can be started again.
  void _abandonStart() {
    for (final w in _workers) {
      w.isolate.kill(priority: Isolate.immediate);
    }
    _workers.clear();
    _pendingHandshake = null;
    _mainInbox?.close();
    _mainInbox = null;
    _started = false;
  }

  /// Sends [job] to the least busy worker and returns its results.
  Stream<R> submit(J job) => submitWithId(job).stream;

  /// The same as [submit], with the id [cancel] takes.
  JobHandle<R> submitWithId(J job) {
    if (_disposed) throw StateError('IsolateWorkerPool disposed');
    if (!_started) throw StateError('IsolateWorkerPool not started');

    final jobId = _nextJobId++;
    final controller = StreamController<R>.broadcast(sync: true);
    _controllers[jobId] = controller;

    final worker = _pickLeastBusy();
    _jobOwners[jobId] = worker;
    worker
      ..pendingJobs += 1
      ..jobsHandled += 1
      ..sendPort.send([jobId, 'job', job]);
    return JobHandle<R>(jobId, controller.stream);
  }

  /// Asks the worker running [jobId] to stop. Cooperative: a worker that does
  /// not check for cancellation runs to completion.
  void cancel(int jobId) {
    if (_disposed) return;
    _jobOwners[jobId]?.sendPort.send([jobId, 'cancel', null]);
  }

  /// Closes every open job stream and kills every worker. Idempotent.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    final controllers = _controllers.values.toList(growable: false);
    _controllers.clear();
    _jobOwners.clear();
    await Future.wait(controllers.map((c) => c.close()));

    for (final w in _workers) {
      w.isolate.kill(priority: Isolate.immediate);
    }
    _workers.clear();

    _mainInbox?.close();
    _mainInbox = null;
  }

  _Worker _pickLeastBusy() {
    var best = _workers.first;
    for (var i = 1; i < _workers.length; i++) {
      if (_workers[i].pendingJobs < best.pendingJobs) best = _workers[i];
    }
    return best;
  }

  void _onMessage(dynamic msg) {
    if (msg is SendPort) {
      // The worker being onboarded right now: start() registers the completer
      // before it spawns, so this always has somewhere to land.
      _pendingHandshake?.complete(msg);
      _pendingHandshake = null;
      return;
    }
    if (msg is! List) {
      CarinaLogger.warning(
        'dropped a ${msg.runtimeType} message',
        channel: _logChannel,
      );
      return;
    }

    if (msg.length == 2 && msg[0] == '__init_echo__') {
      _initEchoes.add(msg[1]);
      return;
    }
    if (msg.length != 3) {
      CarinaLogger.warning(
        'dropped a malformed message of length ${msg.length}',
        channel: _logChannel,
      );
      return;
    }

    final jobId = msg[0] as int;
    final kind = msg[1] as String;
    final payload = msg[2];
    final controller = _controllers[jobId];
    if (controller == null) {
      CarinaLogger.warning(
        'dropped a $kind for job $jobId, which has no controller',
        channel: _logChannel,
      );
      return;
    }

    switch (kind) {
      case 'result':
        controller.add(payload as R);
      case 'error':
        controller.addError(payload as Object? ?? 'worker error');
      case 'done':
        _jobOwners.remove(jobId)?.pendingJobs--;
        _controllers.remove(jobId);
        controller.close();
    }
  }
}

class _Worker {
  _Worker(this.isolate, this.sendPort);

  final Isolate isolate;
  final SendPort sendPort;
  int pendingJobs = 0;
  int jobsHandled = 0;
}
