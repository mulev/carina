/// Where an item's cover image comes from.
///
/// A null `CoverSource` means the item has no cover and the app's placeholder
/// is drawn. [GeneratedCover] is the different case: draw art derived from the
/// item's own title.
///
/// File and asset are separate variants because they load through different
/// widgets — `Image.file` against `Image.asset` — and a `data:` URI rides in
/// [NetworkCover], which is where both donors already carry it.
sealed class CoverSource {
  /// Allows the variants below to be const.
  const CoverSource();

  /// A file on disk, absolute or resolved by the app against its own root.
  const factory CoverSource.file(String path) = FileCover;

  /// A key into the app's bundled assets.
  const factory CoverSource.asset(String path) = AssetCover;

  /// An `http`/`https` URL or a `data:` URI.
  const factory CoverSource.network(String url) = NetworkCover;

  /// Art derived from the item's own title.
  const factory CoverSource.generated() = GeneratedCover;
}

/// A cover read from the file system.
final class FileCover extends CoverSource {
  /// Creates a cover for the image at [path].
  const FileCover(this.path);

  /// Where the image sits on disk.
  final String path;
}

/// A cover bundled with the app.
final class AssetCover extends CoverSource {
  /// Creates a cover for the asset at [path].
  const AssetCover(this.path);

  /// The asset key, as declared in the app's `pubspec.yaml`.
  final String path;
}

/// A cover fetched over the network, or carried inline as a `data:` URI.
final class NetworkCover extends CoverSource {
  /// Creates a cover for the image at [url].
  const NetworkCover(this.url);

  /// An `http`/`https` URL, or a `data:` URI the renderer decodes.
  final String url;
}

/// Art derived from the item's title by the renderer.
///
/// Carries no payload: the title is already on the item.
final class GeneratedCover extends CoverSource {
  /// Creates the generated-art marker.
  const GeneratedCover();
}
