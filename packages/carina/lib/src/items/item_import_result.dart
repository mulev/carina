import 'carina_item.dart';

/// How sure the duplicate check is.
///
/// [definitive] is the hash or identifier verdict. [high] and [low] are the
/// bands a similarity score falls in; the score-to-band mapping lives with the
/// similarity threshold it reads, in the app's import pipeline, not here.
enum DuplicateConfidence {
  /// A hash or identifier match. No score produces it.
  definitive,

  /// A similarity score above the app's high-confidence threshold.
  high,

  /// A similarity score below it.
  low,
}

/// The outcome of adding one item to a collection.
///
/// Generic over the app's own item type, so a caller gets its model back
/// rather than the contract.
sealed class ItemImportResult<T extends CarinaItem> {
  /// Allows the outcomes below to be const.
  const ItemImportResult();
}

/// The item was persisted.
final class ItemImportSuccess<T extends CarinaItem>
    extends ItemImportResult<T> {
  /// Reports [item] as added.
  const ItemImportSuccess(this.item);

  /// The item now in the collection.
  final T item;
}

/// A matching item already exists; nothing was persisted.
final class ItemImportDuplicate<T extends CarinaItem>
    extends ItemImportResult<T> {
  /// Reports a duplicate of [existingItem], with everything needed to add it
  /// anyway or to clean up.
  const ItemImportDuplicate({
    required this.existingItem,
    required this.copiedFilePath,
    this.confidence = DuplicateConfidence.definitive,
  });

  /// The item already in the collection.
  final T existingItem;

  /// Where the incoming file was already copied.
  ///
  /// Relative to the documents root, and the handle the pipeline that
  /// produced this result takes back: `finalizePending` adds the item anyway,
  /// `cancelPending` deletes the copy.
  final String copiedFilePath;

  /// How sure the duplicate check is.
  final DuplicateConfidence confidence;
}

/// The add failed.
base class ItemImportFailure<T extends CarinaItem> extends ItemImportResult<T> {
  /// Reports a failure, with [error] when there is something to say about it.
  const ItemImportFailure({this.error});

  /// What went wrong, already rendered as text. Null when the caller has
  /// nothing to add.
  final String? error;
}

/// The add was refused before any work started.
///
/// Carina never decides this. An app's admission check does — an offline
/// rule, a storage quota, a subscription — and [reason] is the sentence it
/// supplied, already localized.
final class ItemImportRefused<T extends CarinaItem>
    extends ItemImportFailure<T> {
  /// Reports the refusal and the app's own [reason] for it.
  const ItemImportRefused([this.reason]);

  /// Why the app said no, or null when it gave no reason.
  final String? reason;
}

/// The add failed because the collection is at its limit.
///
/// Carina carries the numbers; what the limit is and what it costs to lift are
/// the app's.
final class ItemImportLimitReached<T extends CarinaItem>
    extends ItemImportFailure<T> {
  /// Reports that [currentCount] of [limit] is already used.
  const ItemImportLimitReached({
    required this.currentCount,
    required this.limit,
    this.attemptedCount = 1,
  });

  /// How many items the collection holds now.
  final int currentCount;

  /// How many it may hold.
  final int limit;

  /// How many the caller tried to add.
  final int attemptedCount;
}
