/// The identity evidence an acquired file yields.
///
/// The hash is carina's — it computes one over every file it stores. The
/// external identifier is the processor's: an EPUB's `dc:identifier`, a
/// catalogue id, a seed-packet SKU. Carina never parses content, so it never
/// produces one itself.
final class ItemFingerprint {
  /// Carries whichever evidence the acquisition produced.
  const ItemFingerprint({this.contentHash, this.externalId});

  /// No evidence at all — an item with no file and no identifier.
  static const none = ItemFingerprint();

  /// SHA-256 of the stored file, hex. Null only for items with no file.
  final String? contentHash;

  /// The identifier the kind's processor read out of the content, if any.
  final String? externalId;

  /// Whether this fingerprint can identify anything.
  bool get isEmpty => contentHash == null && externalId == null;
}
