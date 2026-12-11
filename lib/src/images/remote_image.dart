import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'remote_image_cache.dart';

/// An image addressed by URL, decoded from a [RemoteImageCache].
///
/// Replaces [NetworkImage] wherever an app draws a remote image. The difference
/// that matters is not the fetch — it is that these bytes outlive the process,
/// so an image survives a relaunch as well as a scroll.
@immutable
class RemoteImage extends ImageProvider<RemoteImage> {
  /// Creates a provider for [url], reading its bytes through [cache].
  const RemoteImage(this.url, {required this.cache});

  /// Where the bytes come from.
  final String url;

  /// The cache the bytes are read through.
  ///
  /// Deliberately absent from [==] and [hashCode]: Flutter's image cache keys
  /// on this object, so letting the cache instance into equality would let a
  /// test double silently split the key.
  final RemoteImageCache cache;

  /// Decodes performed since the last [debugResetDecodeCount].
  ///
  /// The counter is what proves a reflow or a scroll-back reuses the bitmap
  /// rather than building a new one; there is no other honest way to observe a
  /// decode from a test.
  @visibleForTesting
  static int debugDecodeCount = 0;

  /// Puts [debugDecodeCount] back to zero.
  @visibleForTesting
  static void debugResetDecodeCount() => debugDecodeCount = 0;

  @override
  Future<RemoteImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<RemoteImage>(this);

  @override
  ImageStreamCompleter loadImage(
    RemoteImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _loadCodec(key, decode),
    scale: 1.0,
    debugLabel: key.url,
  );

  Future<ui.Codec> _loadCodec(
    RemoteImage key,
    ImageDecoderCallback decode,
  ) async {
    final bytes = await key.cache.bytesFor(key.url);
    if (bytes == null || bytes.isEmpty) {
      throw StateError('No image bytes for ${key.url}');
    }
    debugDecodeCount++;
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is RemoteImage && other.url == url;

  @override
  int get hashCode => url.hashCode;

  @override
  String toString() => 'RemoteImage("$url")';
}
