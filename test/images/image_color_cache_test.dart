import 'dart:io';

import 'package:carina/images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The dominant-colour cache, one instance per owner. The donor was all static
/// with a `clear()` its suite called in `setUp`; here a fresh instance is the
/// reset, so nothing resets anything.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ImageColorCache', () {
    test('get returns null for unknown path', () {
      expect(ImageColorCache().get('unknown/path.jpg'), isNull);
    });

    test('extract returns null for non-existent file', () async {
      expect(await ImageColorCache().extract('/no/such/file.jpg'), isNull);
    });

    test('a fresh instance starts empty', () {
      final seeded = ImageColorCache()
        ..seed('item/cover.jpg', const Color(0xFF007AFF));

      expect(seeded.get('item/cover.jpg'), const Color(0xFF007AFF));
      expect(ImageColorCache().get('item/cover.jpg'), isNull);
    });

    test('extract returns null when the path is an empty string', () async {
      expect(await ImageColorCache().extract(''), isNull);
    });

    test('seed pre-populates the cache for a given path', () {
      final cache = ImageColorCache()
        ..seed('item/cover.jpg', const Color(0xFF007AFF));

      expect(cache.get('item/cover.jpg'), const Color(0xFF007AFF));
    });

    test(
      'a seeded value is returned by extract without hitting disk',
      () async {
        final cache = ImageColorCache()
          ..seed('no/file.jpg', const Color(0xFFFF0000));

        expect(await cache.extract('no/file.jpg'), const Color(0xFFFF0000));
      },
    );

    test('extract skips extraction when the file is absent', () async {
      final tempDir = Directory.systemTemp.createTempSync('image_color_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final missing = '${tempDir.path}/missing.jpg';
      final cache = ImageColorCache();

      expect(await cache.extract(missing), isNull);
      expect(cache.get(missing), isNull);
    });

    test('extract returns null when decoding fails', () async {
      final tempDir = Directory.systemTemp.createTempSync('image_color_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final imageFile = File('${tempDir.path}/cover.png')
        ..writeAsStringSync('not an image');
      final cache = ImageColorCache();

      expect(await cache.extract(imageFile.path), isNull);
      expect(cache.get(imageFile.path), isNull);
    });

    test('extract caches the resolver result for an existing file', () async {
      final tempDir = Directory.systemTemp.createTempSync('image_color_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final imageFile = File('${tempDir.path}/cover.png')
        ..writeAsStringSync('placeholder bytes');
      final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF336699));
      var resolverCalls = 0;
      final cache = ImageColorCache(
        resolver: (provider) async {
          resolverCalls++;
          expect(provider, isA<FileImage>());
          return scheme;
        },
      );

      final first = await cache.extract(imageFile.path);
      final second = await cache.extract(imageFile.path);

      expect(first, scheme.primary);
      expect(second, scheme.primary);
      expect(cache.get(imageFile.path), scheme.primary);
      expect(resolverCalls, 1);
    });

    test('an injected resolver reaches no other instance', () async {
      final tempDir = Directory.systemTemp.createTempSync('image_color_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final imageFile = File('${tempDir.path}/cover.png')
        ..writeAsStringSync('not an image');
      ImageColorCache(
        resolver: (_) async => ColorScheme.fromSeed(seedColor: Colors.red),
      );

      // The donor's `clear()` had to un-install a static hook. Nothing to
      // un-install here: a second instance never saw the first one's resolver,
      // so it falls back to the real extraction and fails on these bytes.
      expect(await ImageColorCache().extract(imageFile.path), isNull);
    });
  });
}
