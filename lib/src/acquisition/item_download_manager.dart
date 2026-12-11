import 'dart:io';

import 'package:flutter/foundation.dart';

import '../items/carina_item.dart';
import '../items/item_import_result.dart';
import '../items/item_kind.dart';
import '../utils/carina_logger.dart';
import 'item_download_service.dart';
import 'item_import_pipeline.dart';

/// Builds the work one download id stands for.
///
/// Captures only immutable inputs — a URL, a resolved entry — and reports
/// progress through [onProgress]. Reporting null means the run ended without
/// adding anything and without failing: a cooperative cancel, or a caller that
/// decided against the result it got.
typedef DownloadTaskFactory<T extends CarinaItem> =
    Future<ItemImportResult<T>?> Function({
      required void Function(double progress) onProgress,
    });

/// A download failure whose `toString` is the bare message.
///
/// No `Exception: ` prefix, so a service failure reaches a caller's error
/// callback worded exactly as the service reported it.
class _DownloadFailure implements Exception {
  _DownloadFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The inputs a failed id needs to be retried, or a running one cancelled.
class _RetryEntry<T extends CarinaItem> {
  _RetryEntry(this.factory, this.onSuccess, this.onError, this.onCancel);

  final DownloadTaskFactory<T> factory;
  final void Function(ItemImportResult<T> result)? onSuccess;
  final void Function(String error)? onError;
  final void Function()? onCancel;
}

/// Owns per-id download progress and failure state.
///
/// One manager serves every surface that can start a download, so a grid cell
/// and a detail screen render the same progress for the same id. It holds no
/// [BuildContext] and shows no UI: an import that ends as a duplicate is
/// reported to the caller, which decides whether to ask the user.
class ItemDownloadManager<T extends CarinaItem> extends ChangeNotifier {
  /// Downloads through [downloads] and imports through [pipeline].
  ///
  /// [admission] is the app's gate, consulted before a byte is fetched.
  /// Omitted, every download proceeds.
  ItemDownloadManager({
    required this.downloads,
    required this.pipeline,
    this.admission,
  });

  /// The transport downloads go through.
  final ItemDownloadService downloads;

  /// Where a downloaded file is imported.
  final ItemImportPipeline<T> pipeline;

  /// The app's gate, or null to admit everything.
  final AdmissionCheck? admission;

  final Map<String, double> _progress = {};
  final Set<String> _downloading = {};
  final Set<String> _failed = {};
  final Map<String, String> _errors = {};
  final Map<String, _RetryEntry<T>> _retries = {};

  /// Progress of [id], 0.0–1.0, frozen at its last value on failure.
  double getProgress(String id) => _progress[id] ?? 0;

  /// Whether [id] is running right now.
  bool isDownloading(String id) => _downloading.contains(id);

  /// Whether [id] failed and is waiting for a retry or a dismissal.
  bool hasFailed(String id) => _failed.contains(id);

  /// The error recorded for a failed [id], or null.
  String? errorFor(String id) => _errors[id];

  /// Every id running right now.
  List<String> get activeDownloadIds => _downloading.toList();

  /// Every id in a failed state.
  List<String> get failedDownloadIds => _failed.toList();

  /// Whether anything is running. A failed id does not count.
  bool get hasActiveDownloads => _downloading.isNotEmpty;

  /// Whether [id] is running and registered a cancel hook.
  bool canCancel(String id) =>
      isDownloading(id) && _retries[id]?.onCancel != null;

  /// Runs [taskFactory] under [id], tracking its progress and its failure.
  ///
  /// [onSuccess] and [onError] fire after the state is settled and broadcast,
  /// so a callback that throws cannot resurrect a finished download.
  Future<void> run(
    String id, {
    required DownloadTaskFactory<T> taskFactory,
    void Function(ItemImportResult<T> result)? onSuccess,
    void Function(String error)? onError,
    void Function()? onCancel,
  }) async {
    _retries[id] = _RetryEntry(taskFactory, onSuccess, onError, onCancel);
    _downloading.add(id);
    _failed.remove(id);
    _errors.remove(id);
    _progress[id] = 0;
    notifyListeners();

    ItemImportResult<T>? result;
    String? error;
    // Per run, never a field: ids run concurrently, and a shared last percent
    // would let one download suppress another's notification.
    int? lastPercent;
    try {
      result = await taskFactory(
        onProgress: (progress) {
          _progress[id] = progress;
          // A progress bar has a hundred visible states, so broadcasting
          // every HTTP chunk rebuilt the collection for no visible change.
          // Record every chunk, broadcast per percent.
          final percent = (progress * 100).round();
          if (percent == lastPercent) return;
          lastPercent = percent;
          notifyListeners();
        },
      );
    } on Object catch (thrown) {
      error = thrown.toString();
    }

    if (error != null) {
      _failed.add(id);
      // Leaves _progress[id] where it stopped, so a failed card keeps its bar.
      _errors[id] = error;
      _downloading.remove(id);
    } else {
      _clear(id);
    }
    notifyListeners();

    if (error != null) {
      onError?.call(error);
    } else if (result != null) {
      onSuccess?.call(result);
    }
  }

  /// Re-runs the stored task for a failed [id].
  ///
  /// A no-op unless [id] is failed with a task kept, so a double tap on a
  /// failed card cannot start the same download twice.
  Future<void> retry(String id) {
    final entry = _retries[id];
    if (entry == null || !hasFailed(id)) return Future<void>.value();
    return run(
      id,
      taskFactory: entry.factory,
      onSuccess: entry.onSuccess,
      onError: entry.onError,
      onCancel: entry.onCancel,
    );
  }

  /// Trips the cooperative cancel [id] registered, if it is still running.
  ///
  /// Guarded on [canCancel]: a stale card callback firing after a failure is a
  /// no-op, so it cannot poison the entry a later retry reuses.
  void cancel(String id) {
    if (!canCancel(id)) return;
    _retries[id]?.onCancel?.call();
  }

  /// Clears a failed [id] without retrying it.
  void dismiss(String id) {
    _clear(id);
    notifyListeners();
  }

  /// Downloads [url] under [id] and imports it as [kind].
  ///
  /// The import's outcome reaches [onSuccess] whole — including a duplicate
  /// report, which the caller resolves. A refusal or a failure reaches
  /// [onError] and marks [id] failed.
  Future<void> download(
    String id,
    String url,
    ItemKind kind, {
    void Function(ItemImportResult<T> result)? onSuccess,
    void Function(String error)? onError,
  }) => run(
    id,
    taskFactory: ({required onProgress}) =>
        _downloadAndImport(url, kind, onProgress: onProgress),
    onSuccess: onSuccess,
    onError: onError,
  );

  Future<ItemImportResult<T>?> _downloadAndImport(
    String url,
    ItemKind kind, {
    required void Function(double progress) onProgress,
  }) async {
    final gate = admission;
    if (gate != null) {
      final verdict = await gate(1);
      if (!verdict.admitted) {
        throw _DownloadFailure(verdict.reason ?? 'Import refused');
      }
    }

    final downloaded = await downloads.download(
      url,
      onProgress: (progress) => onProgress(progress.percentage),
    );
    final path = downloaded.filePath;
    if (path == null) {
      throw _DownloadFailure(downloaded.error ?? 'Download failed');
    }

    try {
      final result = await pipeline.importFile(path, kind);
      if (result is ItemImportRefused<T>) {
        throw _DownloadFailure(result.reason ?? 'Import refused');
      }
      if (result is ItemImportFailure<T>) {
        throw _DownloadFailure(result.error ?? 'Import failed');
      }
      return result;
    } finally {
      // The pipeline copied what it kept into the store, so the download is
      // spent either way.
      await _deleteDownload(path);
    }
  }

  Future<void> _deleteDownload(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    } on Object catch (error) {
      CarinaLogger.warning(
        'Could not delete a spent download',
        channel: 'Download',
        error: error,
      );
    }
  }

  void _clear(String id) {
    _downloading.remove(id);
    _failed.remove(id);
    _progress.remove(id);
    _errors.remove(id);
    _retries.remove(id);
  }
}
