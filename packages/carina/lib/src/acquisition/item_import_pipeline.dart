import 'dart:io';

import 'package:path/path.dart' as p;

import '../items/carina_item.dart';
import '../items/cover_source.dart';
import '../items/item_import_result.dart';
import '../items/item_kind.dart';
import '../utils/carina_logger.dart';
import 'duplicate_scan.dart';
import 'item_fingerprint.dart';
import 'item_processing_runner.dart';
import 'item_processor.dart';

/// Whether more items may be acquired right now, and why not.
final class AdmissionVerdict {
  /// Admits or refuses; [reason] is the app's own already-localized sentence,
  /// read only when [admitted] is false.
  const AdmissionVerdict({required this.admitted, this.reason});

  /// Whether the acquisition may proceed.
  final bool admitted;

  /// Why it may not, surfaced as `ItemImportRefused.reason`.
  final String? reason;
}

/// Decides whether [count] more items may be acquired right now.
///
/// Returning a refused [AdmissionVerdict] with a `reason` makes the pipeline
/// stop before any work happens — nothing is downloaded, nothing is copied.
///
/// Carina ships no implementation and no policy beyond admitting everything.
/// An app with a subscription rule, an offline rule or a storage-quota rule
/// supplies its own; the rule itself never crosses into the framework.
typedef AdmissionCheck = Future<AdmissionVerdict> Function(int count);

/// Everything carina knows about an item it is about to store.
///
/// The app's persist callback turns this into its own typed model and writes
/// it. Carina never builds a row and never names a column.
final class ImportDraft {
  /// Describes the stored copy and what the processor read from it.
  const ImportDraft({
    required this.storedPath,
    required this.fileName,
    required this.extension,
    required this.kind,
    required this.fingerprint,
    this.title,
    this.subtitle,
    this.cover,
    this.extra,
  });

  /// Where the copy sits, relative to the documents root.
  final String storedPath;

  /// The incoming file's own name, extension included.
  final String fileName;

  /// The lowercased extension, leading dot included.
  final String extension;

  /// Which of the app's declared kinds this is.
  final ItemKind kind;

  /// The identity evidence this acquisition produced.
  final ItemFingerprint fingerprint;

  /// The item's primary label — the processor's, or the file name.
  final String? title;

  /// The item's secondary label, if the processor read one.
  final String? subtitle;

  /// Where the item's cover comes from, if the processor made one.
  final CoverSource? cover;

  /// Kind-specific values carina forwarded untouched.
  final Map<String, Object?>? extra;
}

/// Turns a file on disk into a stored item, or into a duplicate report.
///
/// Admit, process, scan, persist — in that order, so a refused acquisition
/// never copies a byte. The donor checked its limit after the import had
/// already run and deleted the file afterwards; that ordering was an artefact
/// of the limit being checkable only after the fact.
class ItemImportPipeline<T extends CarinaItem> {
  /// Composes the [runner] that processes files, the [duplicates] scan that
  /// recognises them, and the [persist] callback that stores them.
  ///
  /// [admission] is the app's own gate. Omitted, everything is admitted.
  ItemImportPipeline({
    required this.runner,
    required this.duplicates,
    required this._persist,
    this.admission,
  });

  /// Copies, hashes and processes incoming files.
  final ItemProcessingRunner runner;

  /// Recognises an item the collection already holds.
  final DuplicateScan<T> duplicates;

  /// The app's gate, or null to admit everything.
  final AdmissionCheck? admission;

  final Future<T> Function(ImportDraft draft) _persist;

  /// Drafts whose duplicate report the caller has not resolved yet, keyed by
  /// the stored path that is also the result's handle.
  ///
  /// ponytail: in-memory, so a duplicate left unresolved when the app dies
  /// leaves its copy on disk. Bounded by the duplicates one session can raise.
  /// Upgrade path if that stops being true: persist the drafts and sweep the
  /// store directory at startup.
  final Map<String, ImportDraft> _pending = {};

  /// Admits, processes and stores the file at [sourcePath] as [kind].
  ///
  /// [id] groups a retry with its first attempt — two calls with the same id
  /// share one processing run. Returns a success on a genuine add, a duplicate
  /// when a match exists and nothing was written, a refusal when admission
  /// said no, and a failure otherwise.
  Future<ItemImportResult<T>> importFile(
    String sourcePath,
    ItemKind kind, {
    String? id,
  }) async {
    final check = admission;
    if (check != null) {
      final verdict = await check(1);
      if (!verdict.admitted) return ItemImportRefused<T>(verdict.reason);
    }

    final processed = await runner.process(
      // Milliseconds, as the donor's coordinator had it (3eb75a2e:
      // book_import_coordinator.dart:117). The path is in the id because
      // `process` joins two calls that share one, and the donor's service
      // never joined at all: a defaulted id must not make two concurrent
      // imports of different files one run.
      id ?? '${DateTime.now().millisecondsSinceEpoch}_$sourcePath',
      sourcePath,
      kind,
    );
    final storedPath = processed.storedPath;
    final contentHash = processed.contentHash;
    if (storedPath == null || contentHash == null) {
      return ItemImportFailure<T>(
        error: switch (processed.outcome) {
          ProcessingFailed(:final error) => error,
          _ => 'Processing stored no file',
        },
      );
    }

    final metadata = switch (processed.outcome) {
      final ProcessedMetadata read => read,
      NeedsRootIsolate(:final partial) => partial ?? const ProcessedMetadata(),
      ProcessingFailed() => const ProcessedMetadata(),
    };
    final fileName = p.basename(sourcePath);
    return importPrepared(
      ImportDraft(
        storedPath: storedPath,
        fileName: fileName,
        extension: p.extension(fileName).toLowerCase(),
        kind: kind,
        fingerprint: ItemFingerprint(
          contentHash: contentHash,
          externalId: metadata.externalId,
        ),
        title: metadata.title ?? p.basenameWithoutExtension(fileName),
        subtitle: metadata.subtitle,
        cover: metadata.cover,
        extra: metadata.extra,
      ),
    );
  }

  /// The same seam with the file already stored and read.
  ///
  /// The download path and any app path that prepared its own copy enter
  /// here, past the admission gate their own caller already ran.
  Future<ItemImportResult<T>> importPrepared(ImportDraft draft) async {
    try {
      final match = await duplicates.find(
        incoming: draft.fingerprint,
        title: draft.title,
        subtitle: draft.subtitle,
      );
      if (match != null) {
        _pending[draft.storedPath] = draft;
        return ItemImportDuplicate<T>(
          existingItem: match.item,
          copiedFilePath: draft.storedPath,
          confidence: match.confidence,
        );
      }
      return ItemImportSuccess<T>(await _persist(draft));
    } on Object catch (error) {
      CarinaLogger.error(
        'Could not store an acquired item',
        channel: 'Import',
        error: error,
      );
      return ItemImportFailure<T>(error: error.toString());
    }
  }

  /// Completes an import the user resolved with "add anyway".
  Future<ItemImportResult<T>> finalizePending(
    ItemImportDuplicate<T> duplicate,
  ) async {
    final draft = _pending[duplicate.copiedFilePath];
    if (draft == null) {
      return const ItemImportFailure(error: 'No pending import to finalize');
    }
    try {
      final item = await _persist(draft);
      _pending.remove(duplicate.copiedFilePath);
      return ItemImportSuccess<T>(item);
    } on Object catch (error) {
      CarinaLogger.error(
        'Could not finalize a pending import',
        channel: 'Import',
        error: error,
      );
      return ItemImportFailure<T>(error: error.toString());
    }
  }

  /// Deletes the copy an unresolved import left behind.
  ///
  /// A copy that is already gone is not an error: the caller may cancel twice,
  /// and a half-finished acquisition may have cleaned up already.
  Future<void> cancelPending(ItemImportDuplicate<T> duplicate) async {
    _pending.remove(duplicate.copiedFilePath);
    try {
      final file = File(p.join(runner.documentsPath, duplicate.copiedFilePath));
      if (file.existsSync()) await file.delete();
    } on Object catch (error) {
      CarinaLogger.warning(
        'Could not delete a cancelled import',
        channel: 'Import',
        error: error,
      );
    }
  }
}
