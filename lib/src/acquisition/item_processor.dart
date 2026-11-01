import '../items/cover_source.dart';
import '../items/item_kind.dart';

/// Reads whatever an acquired file has to say about itself.
///
/// Runs on a worker isolate, so it MUST be a top-level or static function: a
/// closure cannot cross an isolate boundary. An EPUB parser, a plant-photo
/// classifier and a lesson-manifest reader differ only in this function's
/// body, which is why carina ships none of them.
typedef ItemProcessor =
    Future<ProcessingOutcome> Function(ProcessingRequest request);

/// A kind's background processor and its optional root-isolate continuation.
final class KindProcessors {
  /// Registers [background] for a kind, with [rootIsolate] when the kind has a
  /// plugin-bound pass that can only finish on the root isolate.
  const KindProcessors({required this.background, this.rootIsolate});

  /// Runs on a pooled worker isolate. Must be a top-level or static function.
  final ItemProcessor background;

  /// Runs on the root isolate when [background] returns `NeedsRootIsolate`.
  final ItemProcessor? rootIsolate;
}

/// Everything a processor is given about the file it is reading.
final class ProcessingRequest {
  /// Describes the copy carina already stored and hashed.
  const ProcessingRequest({
    required this.storedPath,
    required this.documentsPath,
    required this.fileName,
    required this.extension,
    required this.contentHash,
    required this.kindId,
  });

  /// Where the copy sits, relative to [documentsPath] — what the store keeps.
  ///
  /// Relative because an iOS container path changes between launches, so an
  /// absolute path persisted today is a dead path tomorrow.
  final String storedPath;

  /// The documents root, absolute: a worker isolate has no path provider.
  final String documentsPath;

  /// The incoming file's name, extension included.
  final String fileName;

  /// The lowercased extension, leading dot included.
  final String extension;

  /// SHA-256 of the stored copy, hex. Carina hashed it before calling.
  final String contentHash;

  /// Which of the app's declared kinds this file was acquired as.
  final String kindId;
}

/// What a processor made of a file.
sealed class ProcessingOutcome {
  /// Allows the outcomes below to be const.
  const ProcessingOutcome();
}

/// Everything the processor could read.
///
/// Every field is optional: a kind that knows nothing about its payload
/// returns `const ProcessedMetadata()` and carina falls back to the file name
/// for the title.
final class ProcessedMetadata extends ProcessingOutcome {
  /// Reports what was read, leaving out what was not.
  const ProcessedMetadata({
    this.title,
    this.subtitle,
    this.cover,
    this.externalId,
    this.extra,
  });

  /// The item's primary label.
  final String? title;

  /// The item's secondary label.
  final String? subtitle;

  /// Where the item's cover image came from.
  final CoverSource? cover;

  /// The identifier the processor read out of the content.
  final String? externalId;

  /// Kind-specific values carina forwards to the persist callback untouched.
  final Map<String, Object?>? extra;
}

/// The processor needs a platform channel and must finish on the root isolate.
///
/// This is how an app reaches a plugin-bound parser without carina ever
/// importing it: the background pass returns what it could read, and the
/// kind's root-isolate continuation finishes the job where the channel works.
final class NeedsRootIsolate extends ProcessingOutcome {
  /// Hands back with [partial] read so far and [note] worth logging.
  const NeedsRootIsolate({this.partial, this.note});

  /// What the worker did manage to read before handing back.
  final ProcessedMetadata? partial;

  /// Non-fatal detail the worker could not log — an isolate's logs reach the
  /// local console only. The runner logs it on the root isolate.
  final String? note;
}

/// The file could not be processed. Carina deletes its copy.
final class ProcessingFailed extends ProcessingOutcome {
  /// Reports [error] as the reason.
  const ProcessingFailed(this.error);

  /// What went wrong, already rendered as text: an exception object is not
  /// guaranteed to survive the isolate boundary.
  final String error;
}

/// The processors an app registered, one entry per kind it can acquire.
///
/// Lookup is by kind id rather than by instance, so an app that builds its
/// kinds twice still resolves — [ItemKind] carries no equality of its own.
class ItemProcessorRegistry {
  /// Holds the processors the app declared, one pair per kind.
  const ItemProcessorRegistry(this._byKind);

  final Map<ItemKind, KindProcessors> _byKind;

  /// The processors registered for [kind], or null when none were.
  ///
  /// A kind with no processor is not an error: carina stores and hashes the
  /// file, and the item carries only what its file name says.
  KindProcessors? processorsFor(ItemKind kind) {
    for (final entry in _byKind.entries) {
      if (entry.key.id == kind.id) return entry.value;
    }
    return null;
  }
}
