import 'package:flutter/widgets.dart' show IconData, immutable;

/// One kind of item an app declares.
///
/// Carina ships no kinds. One reading app declares epub/pdf/audiobook, another
/// declares epub/pdf/cbz/divina, a garden app declares succulent/fern/tree —
/// which is why the list is the app's and the shape is carina's. The file
/// fields are empty for an app whose items are not files.
@immutable
class ItemKind {
  /// Declares a kind. Only [id] and [displayName] are required: a plant has
  /// no extension, no MIME type and no magic bytes.
  const ItemKind({
    required this.id,
    required this.displayName,
    this.extensions = const [],
    this.mimeTypes = const [],
    this.magicBytes,
    this.icon,
  });

  /// Stable, lowercase, persisted by the app. Never shown to a user.
  final String id;

  /// What a user sees. The app passes it already localized — this type sits
  /// upstream of carina's own localization, so a string here is a parameter
  /// rather than a key.
  final String displayName;

  /// File extensions WITHOUT the dot. Empty when the kind is not a file.
  final List<String> extensions;

  /// MIME types that identify this kind. Empty when the kind is not a file.
  final List<String> mimeTypes;

  /// Leading bytes used to validate a file. Null skips validation.
  final List<int>? magicBytes;

  /// The kind's glyph, used by collection chrome and cards.
  final IconData? icon;

  /// True when [bytes] starts with [magicBytes], or when none is declared.
  bool matchesBytes(List<int> bytes) {
    final expected = magicBytes;
    if (expected == null) return true;
    if (bytes.length < expected.length) return false;
    for (var i = 0; i < expected.length; i++) {
      if (bytes[i] != expected[i]) return false;
    }
    return true;
  }
}
