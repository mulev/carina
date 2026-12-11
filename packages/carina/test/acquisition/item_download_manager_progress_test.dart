// The notification half of fablum's `book_download_manager_test.dart`: what a
// listener sees while a download runs. Split from the outcome half when the
// ported file crossed the 300-line gate — the subject here is the per-run
// percent collapse, which is one behaviour with one reason to change.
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
  late ItemDownloadManager<TestItem> manager;

  setUp(() {
    downloads = StubDownloads();
    manager = ItemDownloadManager(
      downloads: downloads,
      pipeline: StubPipeline(),
    );
  });

  tearDown(() => manager.dispose());

  test('propagates progress updates through notifyListeners', () async {
    downloads.onDownload = (onProgress) async {
      for (final received in [25, 50, 100]) {
        onProgress?.call(DownloadProgress(received, 100));
        await Future<void>.delayed(Duration.zero);
      }
      return const ItemDownloadResult.success('/tmp/item.epub');
    };
    final captured = <double>[];
    manager.addListener(() {
      final progress = manager.getProgress('id1');
      if (progress > 0) captured.add(progress);
    });

    await manager.download('id1', _url, testItemKind);

    expect(captured, containsAll(<double>[0.25, 0.5, 1.0]));
  });

  test('sub-percent progress collapses to one notification', () async {
    var notifications = 0;
    manager.addListener(() {
      if (manager.getProgress('id1') > 0) notifications++;
    });

    await manager.run(
      'id1',
      taskFactory: ({required onProgress}) async {
        for (final received in [4001, 4002, 4003, 4004]) {
          onProgress(received / 10000);
          await Future<void>.delayed(Duration.zero);
        }
        return null;
      },
    );

    expect(notifications, 1);
  });

  test(
    'each whole percent notifies once while the raw value keeps up',
    () async {
      final percents = <int>[];
      double? rawAfterSuppressed;
      manager.addListener(() {
        final progress = manager.getProgress('id1');
        if (progress > 0) percents.add((progress * 100).round());
      });

      await manager.run(
        'id1',
        taskFactory: ({required onProgress}) async {
          for (final received in [4000, 4004, 4100, 4149, 4200]) {
            onProgress(received / 10000);
            if (received == 4149) {
              rawAfterSuppressed = manager.getProgress('id1');
            }
            await Future<void>.delayed(Duration.zero);
          }
          return null;
        },
      );

      expect(percents, [40, 41, 42]);
      expect(rawAfterSuppressed, closeTo(0.4149, 1e-9));
    },
  );

  test('start and completion notify unconditionally', () async {
    final captured = <double>[];
    manager.addListener(() => captured.add(manager.getProgress('id1')));

    await manager.run(
      'id1',
      taskFactory: ({required onProgress}) async {
        onProgress(0.5);
        await Future<void>.delayed(Duration.zero);
        onProgress(1);
        await Future<void>.delayed(Duration.zero);
        return ItemImportSuccess(testItem());
      },
    );

    expect(captured.first, 0.0);
    expect(captured, contains(1.0));
  });

  test('a failing download notifies on its terminal state', () async {
    downloads.onDownload = (onProgress) async {
      onProgress?.call(DownloadProgress(5000, 10000));
      return const ItemDownloadResult.failure('Server error');
    };
    var sawFailure = false;
    double? progressAtFailure;
    manager.addListener(() {
      if (manager.hasFailed('id1')) {
        sawFailure = true;
        progressAtFailure = manager.getProgress('id1');
      }
    });

    await manager.download('id1', _url, testItemKind);

    expect(sawFailure, isTrue);
    expect(manager.hasFailed('id1'), isTrue);
    expect(progressAtFailure, 0.5);
  });

  test('two concurrent ids do not suppress each other', () async {
    final gate1 = Completer<void>();
    final gate2 = Completer<void>();
    final progress1 = Completer<void Function(double)>();
    final progress2 = Completer<void Function(double)>();
    final notifications = <String>[];
    manager.addListener(() {
      final first = (manager.getProgress('id1') * 100).round();
      final second = (manager.getProgress('id2') * 100).round();
      notifications.add('$first/$second');
    });

    final one = manager.run(
      'id1',
      taskFactory: ({required onProgress}) async {
        progress1.complete(onProgress);
        await gate1.future;
        return null;
      },
    );
    final two = manager.run(
      'id2',
      taskFactory: ({required onProgress}) async {
        progress2.complete(onProgress);
        await gate2.future;
        return null;
      },
    );
    final notifyFirst = await progress1.future;
    final notifySecond = await progress2.future;
    notifications.clear();

    notifyFirst(0.37);
    notifySecond(0.37);
    notifyFirst(0.38);
    notifySecond(0.38);

    expect(notifications, ['37/0', '37/37', '38/37', '38/38']);

    gate1.complete();
    gate2.complete();
    await one;
    await two;
  });
}
