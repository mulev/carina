import 'dart:async';
import 'dart:io';

import 'package:carina/images.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'image_fixtures.dart';

/// The image provider: one image-cache key per URL, one decode per image, and
/// an error — never a throw — when the bytes do not arrive.
///
/// The donor's fifth case, `without an injected cache it reads the app-wide
/// one`, is dropped: carina ships no app-wide static for it to read.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const imageUrl = 'https://example.com/catalog/22954/cover.medium.jpg';
  final imageBytes = jpegBytes(width: 200, height: 300);

  late Directory dir;
  late List<String> requests;

  RemoteImageCache cacheOverTemp() => RemoteImageCache(
    directoryProvider: () async => dir,
    client: MockClient((request) async {
      requests.add(request.url.toString());
      if (request.url.toString() != imageUrl) {
        return http.Response('not recorded', 404);
      }
      return http.Response.bytes(imageBytes, 200);
    }),
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('remote_image_test');
    requests = [];
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    RemoteImage.debugResetDecodeCount();
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  /// Resolves [provider] and completes when its first frame — or its error —
  /// arrives.
  Future<Object?> settle(ImageProvider<Object> provider) {
    final completer = Completer<Object?>();
    provider
        .resolve(ImageConfiguration.empty)
        .addListener(
          ImageStreamListener(
            (image, _) {
              if (!completer.isCompleted) completer.complete(null);
            },
            onError: (error, _) {
              if (!completer.isCompleted) completer.complete(error);
            },
          ),
        );
    return completer.future;
  }

  test(
    'one URL costs one request and one decode, however often it is resolved',
    () async {
      final cache = cacheOverTemp();

      expect(await settle(RemoteImage(imageUrl, cache: cache)), isNull);
      expect(await settle(RemoteImage(imageUrl, cache: cache)), isNull);

      expect(requests, hasLength(1));
      expect(RemoteImage.debugDecodeCount, 1);
    },
  );

  test('the same URL is the same key', () {
    final cache = cacheOverTemp();

    expect(
      RemoteImage(imageUrl, cache: cache),
      equals(RemoteImage(imageUrl, cache: cache)),
    );
    expect(
      RemoteImage(imageUrl, cache: cache).hashCode,
      RemoteImage(imageUrl, cache: cache).hashCode,
    );
    expect(
      RemoteImage(imageUrl, cache: cache),
      isNot(equals(RemoteImage('https://example.com/other.jpg', cache: cache))),
    );
  });

  test('an injected cache cannot split the key', () {
    final a = RemoteImage(imageUrl, cache: cacheOverTemp());
    final b = RemoteImage(imageUrl, cache: cacheOverTemp());

    expect(a, equals(b));
    expect(a.hashCode, b.hashCode);
  });

  test('bytes that never arrive surface as an image error', () async {
    final cache = cacheOverTemp();

    final error = await settle(
      RemoteImage('https://example.com/nothing.jpg', cache: cache),
    );

    expect(error, isNotNull);
    expect(RemoteImage.debugDecodeCount, 0);
  });
}
