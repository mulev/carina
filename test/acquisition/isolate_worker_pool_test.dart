// Ported from fablum/test/features/reader/services/isolate_worker_pool_test
// .dart (216 lines), unchanged except the import path: the donor's jobs are
// `int` -> `int`, so there is no domain vocabulary to rename.
import 'dart:async';
import 'dart:isolate';

import 'package:carina/acquisition.dart';
import 'package:flutter_test/flutter_test.dart';

// ===== Test worker entry points (top-level so they can be sent to isolates) =====

/// Doubles each int job. Emits a single int result then a done sentinel.
void _doubleWorker(SendPort mainToWorker) {
  final inbox = ReceivePort();
  mainToWorker.send(inbox.sendPort);

  inbox.listen((message) {
    if (message is List && message.length == 3) {
      final jobId = message[0] as int;
      final kind = message[1] as String;
      if (kind != 'job') return;
      final value = message[2] as int;
      mainToWorker
        ..send([jobId, 'result', value * 2])
        ..send([jobId, 'done', null]);
    }
  });
}

/// Echoes the initial payload as the first message after handshake,
/// then doubles ints like [_doubleWorker]. Used to verify `initialPayload`.
void _echoInitWorker(SendPort mainToWorker) {
  final inbox = ReceivePort();
  mainToWorker.send(inbox.sendPort);

  inbox.listen((message) {
    if (message is List && message.length == 2 && message[0] == 'init') {
      mainToWorker.send(['__init_echo__', message[1]]);
      return;
    }
    if (message is List && message.length == 3 && message[1] == 'job') {
      final jobId = message[0] as int;
      final value = message[2] as int;
      mainToWorker
        ..send([jobId, 'result', value * 2])
        ..send([jobId, 'done', null]);
    }
  });
}

/// Honors cancellation. Sleeps briefly between checks so a cancel can land.
void _cancellableWorker(SendPort mainToWorker) {
  final inbox = ReceivePort();
  mainToWorker.send(inbox.sendPort);

  final cancelled = <int>{};

  inbox.listen((message) async {
    if (message is List && message.length == 3) {
      final jobId = message[0] as int;
      final kind = message[1] as String;
      if (kind == 'cancel') {
        cancelled.add(jobId);
        return;
      }
      if (kind != 'job') return;
      final value = message[2] as int;
      await Future<void>.delayed(const Duration(milliseconds: 40));
      if (cancelled.contains(jobId)) {
        mainToWorker.send([jobId, 'done', null]);
        return;
      }
      mainToWorker
        ..send([jobId, 'result', value * 2])
        ..send([jobId, 'done', null]);
    }
  });
}

void main() {
  group('IsolateWorkerPool', () {
    test('start() spawns N workers and resolves after all handshake', () async {
      final pool = IsolateWorkerPool<int, int>(
        size: 3,
        entryPoint: _doubleWorker,
      );
      await pool.start();
      expect(pool.workerCount, 3);
      await pool.dispose();
    });

    test('start() resumes workers spawned in a paused state', () async {
      final pool = IsolateWorkerPool<int, int>.pausedForTesting(
        size: 1,
        entryPoint: _doubleWorker,
      );
      await pool.start().timeout(const Duration(seconds: 2));

      final results = await pool.submit(5).toList();
      expect(results, [10]);

      await pool.dispose();
    });

    test('single job round-trip yields correct result and closes', () async {
      final pool = IsolateWorkerPool<int, int>(
        size: 1,
        entryPoint: _doubleWorker,
      );
      await pool.start();

      final results = await pool.submit(3).toList();
      expect(results, [6]);

      await pool.dispose();
    });

    test('concurrent jobs all complete with correct values', () async {
      final pool = IsolateWorkerPool<int, int>(
        size: 2,
        entryPoint: _doubleWorker,
      );
      await pool.start();

      final futures = <Future<List<int>>>[
        for (var i = 1; i <= 10; i++) pool.submit(i).toList(),
      ];
      final results = await Future.wait(futures);
      for (var i = 0; i < 10; i++) {
        expect(results[i], [(i + 1) * 2]);
      }

      await pool.dispose();
    });

    test('jobs are distributed across workers (least-busy routing)', () async {
      final pool = IsolateWorkerPool<int, int>(
        size: 3,
        entryPoint: _doubleWorker,
      );
      await pool.start();

      // Fire 9 jobs synchronously then await; least-busy routing should
      // give each worker roughly the same number of jobs.
      final futures = <Future<List<int>>>[
        for (var i = 0; i < 9; i++) pool.submit(i).toList(),
      ];
      await Future.wait(futures);

      final counts = pool.debugJobsHandledPerWorker;
      expect(counts.length, 3);
      expect(counts.reduce((a, b) => a + b), 9);
      // Each worker must handle at least 1 job — distribution is balanced.
      for (final c in counts) {
        expect(c, greaterThanOrEqualTo(1));
      }

      await pool.dispose();
    });

    test('cancel closes the stream without emitting a result', () async {
      final pool = IsolateWorkerPool<int, int>(
        size: 1,
        entryPoint: _cancellableWorker,
      );
      await pool.start();

      final handle = pool.submitWithId(7);
      // Cancel almost immediately so the worker hits its cancel check first.
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 5), () {
          pool.cancel(handle.jobId);
        }),
      );

      final results = await handle.stream.toList();
      expect(results, isEmpty);

      await pool.dispose();
    });

    test('dispose kills isolates and rejects further submits', () async {
      final pool = IsolateWorkerPool<int, int>(
        size: 2,
        entryPoint: _doubleWorker,
      );
      await pool.start();
      await pool.dispose();

      expect(() => pool.submit(1), throwsStateError);
    });

    test('initial payload reaches every worker before first job', () async {
      final pool = IsolateWorkerPool<int, int>(
        size: 2,
        entryPoint: _echoInitWorker,
        initialPayload: 'hello',
      );
      await pool.start();

      // Give workers a moment to send their init echo, which the pool
      // collects via its debugInitEchoes channel.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final echoes = pool.debugInitEchoes;
      expect(echoes.length, 2);
      for (final e in echoes) {
        expect(e, 'hello');
      }

      // Worker still works for jobs after init.
      final results = await pool.submit(4).toList();
      expect(results, [8]);

      await pool.dispose();
    });
  });
}
