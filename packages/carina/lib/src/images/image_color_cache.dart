import 'dart:io';

import 'package:flutter/material.dart';

/// Extracts and caches the dominant colour of an image file, keyed by path.
///
/// One instance per owner, not one per app. The donor was an all-static class
/// whose suite called `clear()` in `setUp`; here a fresh [ImageColorCache] is
/// the reset, which is why there is no `clear` and no static hook to install.
class ImageColorCache {
  /// Creates an empty cache.
  ///
  /// [resolver] replaces [ColorScheme.fromImageProvider], which is what a test
  /// injects to answer without decoding an image.
  ImageColorCache({
    Future<ColorScheme> Function(ImageProvider<Object>)? resolver,
  }) : _resolve = resolver ?? _fromImageProvider;

  final Future<ColorScheme> Function(ImageProvider<Object>) _resolve;
  final Map<String, Color> _cache = {};

  static Future<ColorScheme> _fromImageProvider(
    ImageProvider<Object> provider,
  ) => ColorScheme.fromImageProvider(provider: provider);

  /// The cached colour for [path], or null if it has not been extracted.
  Color? get(String path) => _cache[path];

  /// The dominant colour of the image at [path], cached after the first call.
  ///
  /// Null when the path is empty, the file is absent, or extraction fails —
  /// and a failure is not cached, so a later call tries again.
  Future<Color?> extract(String path) async {
    if (path.isEmpty) return null;

    final cached = _cache[path];
    if (cached != null) return cached;

    final file = File(path);
    if (!file.existsSync()) return null;

    try {
      final scheme = await _resolve(FileImage(file));
      _cache[path] = scheme.primary;
      return scheme.primary;
    } on Object catch (_) {
      return null;
    }
  }

  /// Pre-populates the cache with [color] for [path].
  void seed(String path, Color color) => _cache[path] = color;
}
