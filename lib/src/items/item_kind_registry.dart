import 'item_kind.dart';

/// The kinds one app declares, and the lookups carina performs over them.
///
/// Carina never constructs a registry with contents. The app builds one and
/// hands it in, which is what keeps the list of formats out of the framework:
/// the donors' own lists already disagree, so neither could have been shipped
/// here.
class ItemKindRegistry {
  /// Holds the [kinds] the app declared, in declaration order.
  const ItemKindRegistry(this.kinds);

  /// Every kind this app declares. Lookup order is declaration order.
  final List<ItemKind> kinds;

  /// The kind with this [id], or null.
  ItemKind? byId(String id) {
    for (final kind in kinds) {
      if (kind.id == id) return kind;
    }
    return null;
  }

  /// The kind claiming this [extension], given WITHOUT a dot.
  /// Case-insensitive.
  ItemKind? fromExtension(String extension) {
    final lower = extension.toLowerCase();
    for (final kind in kinds) {
      if (kind.extensions.contains(lower)) return kind;
    }
    return null;
  }

  /// The kind claiming [dottedExtension], given WITH a leading dot.
  ///
  /// Null when [dottedExtension] has no dot, so a caller cannot pass the wrong
  /// form and silently get a miss.
  ItemKind? fromDottedExtension(String dottedExtension) {
    if (!dottedExtension.startsWith('.')) return null;
    return fromExtension(dottedExtension.substring(1));
  }

  /// The kind whose MIME type is contained in [mimeType].
  ///
  /// Containment, not equality: a server may append parameters such as
  /// `;profile=...`.
  ItemKind? fromMimeType(String mimeType) {
    final lower = mimeType.toLowerCase();
    for (final kind in kinds) {
      if (kind.mimeTypes.any(lower.contains)) return kind;
    }
    return null;
  }

  /// Every declared extension, undotted — the file picker's filter.
  List<String> get extensions =>
      kinds.expand((kind) => kind.extensions).toList();

  /// Every declared extension, dotted — the folder scanner's filter.
  Set<String> get dottedExtensions =>
      kinds.expand((kind) => kind.extensions.map((e) => '.$e')).toSet();
}
