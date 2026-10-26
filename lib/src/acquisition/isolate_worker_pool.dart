import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show visibleForTesting;

/// A worker isolate's entry point, which receives the port it answers on.
typedef WorkerEntryPoint = void Function(SendPort mainToWorker);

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
  }) : _spawnPaused = false,
       assert(size > 0, 'pool size must be > 0');

  /// Spawns the isolates paused, so a test can prove [start] resumes them.
  @visibleForTesting
  IsolateWorkerPool.pausedForTesting({
    required this.size,
    required this.entryPoint,
    this.initialPayload,
  }) : _spawnPaused = true,
       assert(size > 0, 'pool size must be > 0');

  /// How many workers this pool runs.
  final int size;

  /// What each worker runs.
  final WorkerEntryPoint entryPoint;

  /// Sent to every worker after its handshake, or null to send nothing.
  final Object? initialPayload;

  final bool _spawnPaused;

  final List<_Worker> _workers = [];
  final Map<int, StreamController<R>> _controllers = {};
  final Map<int, _Worker> _jobOwners = {};
  final List<Object?> _initEchoes = [];

  ReceivePort? _mainInbox;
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
  Future<void> start() async {
    if (_started) return;
    _started = true;

    final inbox = ReceivePort();
    _mainInbox = inbox;
    inbox.listen(_onMessage);

    for (var i = 0; i < size; i++) {
      final isolate = await Isolate.spawn<SendPort>(
        entryPoint,
        inbox.sendPort,
        paused: _spawnPaused,
      );
      _workers.add(_Worker(isolate, Completer<SendPort>()));
      final pauseCapability = isolate.pauseCapability;
      if (pauseCapability != null) {
        isolate.resume(pauseCapability);
      }
    }

    for (final w in _workers) {
      w.sendPort = await w.handshake.future;
      if (initialPayload != null) {
        w.sendPort!.send(['init', initialPayload]);
      }
    }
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
    worker
      ..pendingJobs += 1
      ..jobsHandled += 1;
    _jobOwners[jobId] = worker;

    worker.sendPort!.send([jobId, 'job', job]);
    return JobHandle<R>(jobId, controller.stream);
  }

  /// Asks the worker running [jobId] to stop. Cooperative: a worker that does
  /// not check for cancellation runs to completion.
  void cancel(int jobId) {
    if (_disposed) return;
    _jobOwners[jobId]?.sendPort?.send([jobId, 'cancel', null]);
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
      for (final w in _workers) {
        if (!w.handshake.isCompleted) {
          w.handshake.complete(msg);
          return;
        }
      }
      return;
    }
    if (msg is! List) return;

    if (msg.length == 2 && msg[0] == '__init_echo__') {
      _initEchoes.add(msg[1]);
      return;
    }
    if (msg.length != 3) return;

    final jobId = msg[0] as int;
    final kind = msg[1] as String;
    final payload = msg[2];
    final controller = _controllers[jobId];
    if (controller == null) return;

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
  _Worker(this.isolate, this.handshake);

  final Isolate isolate;
  final Completer<SendPort> handshake;
  SendPort? sendPort;
  int pendingJobs = 0;
  int jobsHandled = 0;
}
