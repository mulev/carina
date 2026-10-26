// The two seams the download manager owns, stubbed. Both suites that drive
// the manager need the same pair, and `implements` keeps them honest: adding
// a member to either production type breaks these files rather than letting a
// stale stub answer for it.
import 'package:carina/acquisition.dart';
import 'package:carina/items.dart';
import 'package:carina/services.dart';

import '../helpers/test_item.dart';

/// Answers downloads from a script instead of the network.
class StubDownloads implements ItemDownloadService {
  @override
  DownloadAcceptance get acceptance =>
      const DownloadAcceptance(extensions: {'.epub'});

  /// What the next download does, or null for a plain success.
  Future<ItemDownloadResult> Function(
    void Function(DownloadProgress)? onProgress,
  )?
  onDownload;

  /// Every URL asked for, in order.
  final urls = <String>[];

  @override
  Future<ItemDownloadResult> download(
    String url, {
    void Function(DownloadProgress)? onProgress,
  }) {
    urls.add(url);
    final scripted = onDownload;
    return scripted == null
        ? Future.value(const ItemDownloadResult.success('/tmp/item.epub'))
        : scripted(onProgress);
  }
}

/// Reports a fixed import outcome and records what it was asked to import.
class StubPipeline implements ItemImportPipeline<TestItem> {
  /// What [importFile] reports.
  ItemImportResult<TestItem> result = ItemImportSuccess(testItem());

  /// Every import asked for, in order.
  final imports = <({String path, ItemKind kind})>[];

  @override
  Future<ItemImportResult<TestItem>> importFile(
    String sourcePath,
    ItemKind kind, {
    String? id,
  }) {
    imports.add((path: sourcePath, kind: kind));
    return Future.value(result);
  }

  @override
  AdmissionCheck? get admission => null;

  @override
  DuplicateScan<TestItem> get duplicates => throw UnimplementedError();

  @override
  ItemProcessingRunner get runner => throw UnimplementedError();

  @override
  Future<ItemImportResult<TestItem>> importPrepared(ImportDraft draft) =>
      throw UnimplementedError();

  /// What [finalizePending] reports.
  ItemImportResult<TestItem> finalizeResult = ItemImportSuccess(testItem());

  /// Every duplicate the caller added anyway.
  final finalized = <ItemImportDuplicate<TestItem>>[];

  /// Every duplicate the caller walked away from.
  final cancelled = <ItemImportDuplicate<TestItem>>[];

  @override
  Future<ItemImportResult<TestItem>> finalizePending(
    ItemImportDuplicate<TestItem> duplicate,
  ) {
    finalized.add(duplicate);
    return Future.value(finalizeResult);
  }

  @override
  Future<void> cancelPending(ItemImportDuplicate<TestItem> duplicate) {
    cancelled.add(duplicate);
    return Future<void>.value();
  }
}
