// Ported from fablum's `book_download_manager_test.dart`. Every call site
// loses the `context:` argument and every `testWidgets` becomes a `test`: the
// donor pumped a widget only to mint a BuildContext for the duplicate sheet,
// which carina's manager never shows. Two donor cases have no counterpart —
// the `sourceLanguage` forwarding one (app vocabulary; the kind-forwarding
// case below is its analogue) and the unmounted-context one (there is no
// context to unmount). The two admission cases at the end are new: they
// replace `book_download_manager_limit_test.dart`, which asserted the same
// cleanup under a premium entitlement.
import 'dart:async';
import 'dart:io';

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

  test('reports no active downloads before anything starts', () {
    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.getProgress('id1'), 0.0);
    expect(manager.activeDownloadIds, isEmpty);
    expect(manager.hasActiveDownloads, isFalse);
  });

  test(
    'marks the id as downloading and zeroes its progress on start',
    () async {
      var wasDownloading = false;
      var progressOnStart = -1.0;
      manager.addListener(() {
        if (manager.isDownloading('id1') && progressOnStart < 0) {
          wasDownloading = true;
          progressOnStart = manager.getProgress('id1');
        }
      });

      await manager.download('id1', _url, testItemKind);

      expect(wasDownloading, isTrue);
      expect(progressOnStart, 0.0);
    },
  );

  test('clears its state after a successful download', () async {
    await manager.download('id1', _url, testItemKind);

    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.getProgress('id1'), 0.0);
    expect(manager.activeDownloadIds, isEmpty);
  });

  test('calls onSuccess with the imported item', () async {
    pipeline.result = ItemImportSuccess(testItem(id: 'stored-1'));
    ItemImportResult<TestItem>? received;

    await manager.download(
      'id1',
      _url,
      testItemKind,
      onSuccess: (result) => received = result,
    );

    expect(received, isA<ItemImportSuccess<TestItem>>());
    expect((received! as ItemImportSuccess<TestItem>).item.id, 'stored-1');
  });

  test(
    'hands a duplicate report to onSuccess for the caller to resolve',
    () async {
      pipeline.result = ItemImportDuplicate(
        existingItem: testItem(id: 'existing'),
        copiedFilePath: 'items/1_item.epub',
      );
      ItemImportResult<TestItem>? received;

      await manager.download(
        'id1',
        _url,
        testItemKind,
        onSuccess: (result) => received = result,
      );

      expect(received, isA<ItemImportDuplicate<TestItem>>());
      expect(manager.hasFailed('id1'), isFalse);
    },
  );

  test('forwards the kind and the downloaded path to the pipeline', () async {
    downloads.onDownload = (_) async =>
        const ItemDownloadResult.success('/tmp/downloaded.epub');

    await manager.download('id1', _url, testItemKind);

    expect(downloads.urls, [_url]);
    expect(pipeline.imports.single.path, '/tmp/downloaded.epub');
    expect(pipeline.imports.single.kind, testItemKind);
  });

  test('reports a download failure through onError and clears', () async {
    downloads.onDownload = (_) async =>
        const ItemDownloadResult.failure('Network error');
    String? error;

    await manager.download(
      'id1',
      _url,
      testItemKind,
      onError: (e) => error = e,
    );

    expect(error, contains('Network error'));
    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.activeDownloadIds, isEmpty);
  });

  test('reports a thrown download through onError and clears', () async {
    downloads.onDownload = (_) async => throw Exception('Connection refused');
    String? error;

    await manager.download(
      'id1',
      _url,
      testItemKind,
      onError: (e) => error = e,
    );

    expect(error, contains('Connection refused'));
    expect(manager.isDownloading('id1'), isFalse);
  });

  test('does not call onSuccess when the task reports nothing', () async {
    var called = false;

    await manager.run(
      'id1',
      taskFactory: ({required onProgress}) async => null,
      onSuccess: (_) => called = true,
    );

    expect(called, isFalse);
  });

  test('tracks concurrent ids independently', () async {
    final first = Completer<void>();
    final second = Completer<void>();

    final one = manager.run(
      'id1',
      taskFactory: ({required onProgress}) async {
        await first.future;
        return null;
      },
    );
    final two = manager.run(
      'id2',
      taskFactory: ({required onProgress}) async {
        await second.future;
        return null;
      },
    );
    await Future<void>.delayed(Duration.zero);

    expect(manager.isDownloading('id1'), isTrue);
    expect(manager.isDownloading('id2'), isTrue);
    expect(manager.activeDownloadIds, hasLength(2));
    expect(manager.hasActiveDownloads, isTrue);

    first.complete();
    await one;

    expect(manager.isDownloading('id1'), isFalse);
    expect(manager.isDownloading('id2'), isTrue);

    second.complete();
    await two;

    expect(manager.hasActiveDownloads, isFalse);
  });

  test('activeDownloadIds holds an id only while it runs', () async {
    final gate = Completer<void>();
    final running = manager.run(
      'id1',
      taskFactory: ({required onProgress}) async {
        await gate.future;
        return null;
      },
    );
    await Future<void>.delayed(Duration.zero);

    expect(manager.activeDownloadIds, contains('id1'));

    gate.complete();
    await running;

    expect(manager.activeDownloadIds, isNot(contains('id1')));
  });

  test(
    'a refused admission downloads nothing and reports the reason',
    () async {
      final gated = ItemDownloadManager<TestItem>(
        downloads: downloads,
        pipeline: pipeline,
        admission: (count) async => (admitted: false, reason: 'Not right now'),
      );
      addTearDown(gated.dispose);
      String? error;

      await gated.download(
        'id1',
        _url,
        testItemKind,
        onError: (e) => error = e,
      );

      expect(error, 'Not right now');
      expect(downloads.urls, isEmpty);
      expect(pipeline.imports, isEmpty);
      expect(gated.hasFailed('id1'), isTrue);
    },
  );

  test('a refusal from the pipeline deletes the downloaded file', () async {
    final temporary = File(
      '${Directory.systemTemp.createTempSync('carina_manager_').path}/item.epub',
    )..writeAsStringSync('bytes');
    addTearDown(() => temporary.parent.deleteSync(recursive: true));
    downloads.onDownload = (_) async =>
        ItemDownloadResult.success(temporary.path);
    pipeline.result = ItemImportRefused<TestItem>('Not right now');
    String? error;

    await manager.download(
      'id1',
      _url,
      testItemKind,
      onError: (e) => error = e,
    );

    expect(error, 'Not right now');
    expect(temporary.existsSync(), isFalse);
    expect(manager.hasFailed('id1'), isTrue);
  });
}
