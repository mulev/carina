// Ported from fablum's `book_download_manager_retry_test.dart`, all 10 cases.
// The `context:` argument is gone from every call and `retry` takes none, so
// the donor's "retry never operates on a stale context" concern has no
// carina counterpart. Every assertion is the donor's.
import 'dart:async';

import 'package:carina/acquisition.dart';
import 'package:carina/items.dart';
import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_item.dart';
import 'stub_acquisition.dart';

const _url = 'https://example.com/item.epub';

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  late StubDownloads downloads;
  late StubPipeline pipeline;
  late ItemDownloadManager<TestItem> manager;

  setUp(() {
    downloads = StubDownloads();
    pipeline = StubPipeline();
    manager = ItemDownloadManager(downloads: downloads, pipeline: pipeline);
  });

  tearDown(() => manager.dispose());

  test(
    'a failed download freezes its progress and records the error',
    () async {
      downloads.onDownload = (onProgress) async {
        onProgress?.call(DownloadProgress(40, 100));
        return const ItemDownloadResult.failure('Network error');
      };
      String? error;

      await manager.download(
        'id1',
        _url,
        testItemKind,
        onError: (e) => error = e,
      );

      expect(manager.hasFailed('id1'), isTrue);
      expect(manager.getProgress('id1'), 0.4);
      expect(manager.errorFor('id1'), 'Network error');
      expect(manager.activeDownloadIds, isNot(contains('id1')));
      expect(manager.hasActiveDownloads, isFalse);
      expect(manager.failedDownloadIds, contains('id1'));
      expect(error, 'Network error');
    },
  );

  test('retry re-runs the stored task and clears the failure', () async {
    var attempt = 0;
    downloads.onDownload = (_) async {
      attempt++;
      return attempt == 1
          ? const ItemDownloadResult.failure('Network error')
          : const ItemDownloadResult.success('/tmp/item.epub');
    };
    pipeline.result = ItemImportSuccess(testItem(id: 'stored-3'));
    ItemImportResult<TestItem>? success;

    await manager.download(
      'id1',
      _url,
      testItemKind,
      onSuccess: (result) => success = result,
    );
    expect(manager.hasFailed('id1'), isTrue);
    expect(success, isNull);

    var sawInProgress = false;
    manager.addListener(() {
      if (manager.isDownloading('id1')) sawInProgress = true;
    });
    await manager.retry('id1');

    expect(sawInProgress, isTrue);
    expect(manager.hasFailed('id1'), isFalse);
    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.errorFor('id1'), isNull);
    expect((success! as ItemImportSuccess<TestItem>).item.id, 'stored-3');
  });

  test('dismiss clears the failed state', () async {
    await manager.run(
      'id1',
      taskFactory: ({required onProgress}) async => throw Exception('boom'),
    );
    expect(manager.hasFailed('id1'), isTrue);

    manager.dismiss('id1');

    expect(manager.hasFailed('id1'), isFalse);
    expect(manager.failedDownloadIds, isNot(contains('id1')));
    expect(manager.errorFor('id1'), isNull);
  });

  test('a task that reports nothing clears without a failure', () async {
    await manager.run(
      'id1',
      taskFactory: ({required onProgress}) async => null,
    );

    expect(manager.hasFailed('id1'), isFalse);
    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.failedDownloadIds, isEmpty);
    expect(manager.getProgress('id1'), 0.0);
  });

  test('every state transition notifies', () async {
    var notifications = 0;
    manager.addListener(() => notifications++);

    await manager.run(
      'id1',
      taskFactory: ({required onProgress}) async {
        onProgress(0.5);
        return null;
      },
    );

    expect(notifications, greaterThanOrEqualTo(3));
  });

  test('a throwing callback does not resurrect a finished download', () async {
    Object? caught;
    try {
      await manager.run(
        'id1',
        taskFactory: ({required onProgress}) async =>
            ItemImportSuccess(testItem(id: 'stored-9')),
        onSuccess: (_) => throw StateError('boom'),
      );
    } on StateError catch (error) {
      caught = error;
    }

    expect(caught, isA<StateError>());
    expect(manager.hasFailed('id1'), isFalse);
    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.failedDownloadIds, isEmpty);
  });

  test('cancel trips the hook a run registered', () async {
    var cancelled = false;
    final gate = Completer<void>();

    final running = manager.run(
      'id1',
      taskFactory: ({required onProgress}) async {
        await gate.future;
        return null;
      },
      onCancel: () => cancelled = true,
    );
    await Future<void>.delayed(Duration.zero);

    expect(manager.canCancel('id1'), isTrue);

    manager.cancel('id1');
    expect(cancelled, isTrue);

    gate.complete();
    await running;

    expect(manager.hasFailed('id1'), isFalse);
    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.failedDownloadIds, isEmpty);
  });

  test('a download registers no cancel hook', () async {
    final gate = Completer<void>();
    downloads.onDownload = (_) async {
      await gate.future;
      return const ItemDownloadResult.success('/tmp/item.epub');
    };

    final running = manager.download('id1', _url, testItemKind);
    await Future<void>.delayed(Duration.zero);

    expect(manager.isDownloading('id1'), isTrue);
    expect(manager.canCancel('id1'), isFalse);

    gate.complete();
    await running;
  });

  test('cancel is a no-op once the id has failed', () async {
    var cancelled = false;

    await manager.run(
      'id1',
      taskFactory: ({required onProgress}) async => throw Exception('boom'),
      onCancel: () => cancelled = true,
    );

    expect(manager.hasFailed('id1'), isTrue);
    expect(manager.canCancel('id1'), isFalse);

    manager.cancel('id1');
    expect(cancelled, isFalse);
  });

  test('a second retry while the first runs is ignored', () async {
    var runs = 0;
    final gate = Completer<void>();
    Future<ItemImportResult<TestItem>?> factory({
      required void Function(double progress) onProgress,
    }) async {
      runs++;
      if (runs == 1) throw Exception('boom');
      await gate.future;
      return ItemImportSuccess(testItem());
    }

    await manager.run('id1', taskFactory: factory);
    expect(manager.hasFailed('id1'), isTrue);
    expect(runs, 1);

    final first = manager.retry('id1');
    await Future<void>.delayed(Duration.zero);
    expect(manager.isDownloading('id1'), isTrue);

    final second = manager.retry('id1');
    await Future<void>.delayed(Duration.zero);
    expect(runs, 2);

    gate.complete();
    await Future.wait([first, second]);

    expect(runs, 2);
    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.hasFailed('id1'), isFalse);
  });
}
