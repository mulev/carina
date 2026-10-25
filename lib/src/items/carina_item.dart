import 'cover_source.dart';
import 'item_kind.dart';

/// The shape every carina collection widget reads.
///
/// App models implement this and keep their own typed fields. Carina never
/// defines an item class, only what it needs to read from one: a book, a
/// comic, a plant and a lesson are the same seven answers in different
/// vocabulary. Anything domain-specific — a file path, a hash, a language tag,
/// a watering date — stays on the app's model, where its type is known.
abstract interface class CarinaItem {
  /// Stable identity. A row id, a uuid, or a remote entry id — the app
  /// decides, carina only compares and keys on it.
  String get id;

  /// The item's primary label.
  String get title;

  /// The secondary label, or null when the app has none to show.
  String? get subtitle;

  /// Where the cover image comes from, or null for no cover.
  CoverSource? get cover;

  /// Which of the app's declared kinds this item is.
  ItemKind get kind;

  /// When the item entered the collection.
  DateTime get addedAt;

  /// When the item was last opened, or null if it never was.
  DateTime? get openedAt;
}
