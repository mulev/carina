import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:carina/images.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'image_fixtures.dart';

/// The byte layer behind every remote image: what it fetches, what it keeps
/// and what it throws away. Nothing here reaches the network — the cache takes
/// its client, so the suite hands it a [MockClient].
void main() {
  const imageUrl = 'https://example.com/catalog/22954/cover.medium.jpg';
  final imageBytes = jpegBytes(width: 200, height: 300);

  late Directory dir;

  setUp(() async {
    CarinaLogger.enableTestMode();
    dir = await Directory.systemTemp.createTemp('remote_image_cache_test');
  });

  tearDown(() async {
    CarinaLogger.disableTestMode();
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  /// A cache over the temp directory, answering [bodies] and counting what it
  /// was asked for.
  ({RemoteImageCache cache, List<String> requests}) cacheServing(
    Map<String, Uint8List> bodies, {
    int maxBytes = RemoteImageCache.defaultMaxBytes,
  }) {
    final requests = <String>[];
    final cache = RemoteImageCache(
      directoryProvider: () async => dir,
      client: MockClient((request) async {
        requests.add(request.url.toString());
        final body = bodies[request.url.toString()];
        if (body == null) return http.Response('not recorded', 404);
        return http.Response.bytes(body, 200);
      }),
      maxBytes: maxBytes,
    );
    return (cache: cache, requests: requests);
  }

  Future<List<FileSystemEntity>> filesOnDisk() async {
    final cacheDir = Directory('${dir.path}/image_cache');
    if (!cacheDir.existsSync()) return const [];
    return cacheDir.listSync();
  }

  group('a host that never answers', () {
    test('gives up on the deadline and leaves the URL refetchable', () async {
      // Regression: the fetch was unbounded, so a half-open connection parked
      // the URL in the in-flight map for the life of the process — the
      // fallback never drew and a scroll-back could never refetch.
      final cache = RemoteImageCache(
        directoryProvider: () async => dir,
        fetchTimeout: const Duration(milliseconds: 50),
        client: MockClient((request) => Completer<http.Response>().future),
      );

      expect(await cache.bytesFor(imageUrl), isNull);
      expect(await cache.bytesFor(imageUrl), isNull);
    });
  });

  group('the directory an app names', () {
    test('is where the bytes land', () async {
      // An app migrating onto carina keeps the cache its users already have
      // on disk, instead of stranding it under a new name.
      final cache = RemoteImageCache(
        directoryProvider: () async => dir,
        directoryName: 'cover_cache',
        client: MockClient(
          (request) async => http.Response.bytes(imageBytes, 200),
        ),
      );

      expect(await cache.bytesFor(imageUrl), isNotNull);
      expect(Directory('${dir.path}/cover_cache').listSync(), hasLength(1));
      expect(Directory('${dir.path}/image_cache').existsSync(), isFalse);
    });
  });

  group('a data: image', () {
    test(
      'is answered from the URL, with no request and nothing on disk',
      () async {
        final uri = coverJpegDataUri();
        final served = cacheServing(const {});

        final bytes = await served.cache.bytesFor(uri);

        expect(bytes, Uri.parse(uri).data!.contentAsBytes());
        expect(
          served.requests,
          isEmpty,
          reason: 'a data: URL cannot be fetched',
        );
        expect(await filesOnDisk(), isEmpty);
      },
    );

    test('that is only an icon is no image at all', () async {
      final uri = iconPngDataUri();
      final served = cacheServing(const {});

      expect(await served.cache.bytesFor(uri), isNull);
      expect(served.requests, isEmpty);
    });
  });

  test('a miss fetches the image once and returns its bytes', () async {
    final served = cacheServing({imageUrl: imageBytes});

    final bytes = await served.cache.bytesFor(imageUrl);

    expect(bytes, imageBytes);
    expect(served.requests, [imageUrl]);
    expect(await filesOnDisk(), hasLength(1));
  });

  test('a hit costs no second request', () async {
    final served = cacheServing({imageUrl: imageBytes});

    await served.cache.bytesFor(imageUrl);
    final second = await served.cache.bytesFor(imageUrl);

    expect(second, imageBytes);
    expect(served.requests, hasLength(1));
  });

  test('bytes written by one cache are read by the next', () async {
    final first = cacheServing({imageUrl: imageBytes});
    await first.cache.bytesFor(imageUrl);

    // The relaunch: a new cache, the same directory, nothing in memory.
    final second = cacheServing({imageUrl: imageBytes});
    final bytes = await second.cache.bytesFor(imageUrl);

    expect(bytes, imageBytes);
    expect(second.requests, isEmpty);
  });

  test(
    'a cached file that cannot be read answers null, not an error',
    () async {
      // `_trim` deletes least-recently-read files while other tiles are still
      // reading them, so the disk branch can fail. The promise is "null for
      // anything that is not a usable body" — an exception here reaches every
      // concurrent caller for that URL through the shared future and leaves
      // the tile on its placeholder for the life of the image cache entry.
      final served = cacheServing({imageUrl: imageBytes});
      await served.cache.bytesFor(imageUrl);
      final file = (await filesOnDisk()).single as File;

      await Process.run('chmod', ['000', file.path]);
      addTearDown(() => Process.run('chmod', ['644', file.path]));
      // Without this the case is vacuous wherever the mode does not bite.
      await expectLater(
        file.readAsBytes(),
        throwsA(isA<FileSystemException>()),
      );

      expect(await served.cache.bytesFor(imageUrl), isNull);
      expect(served.requests, hasLength(1));
    },
  );

  test('two callers asking at once share one fetch', () async {
    final served = cacheServing({imageUrl: imageBytes});

    final both = await Future.wait([
      served.cache.bytesFor(imageUrl),
      served.cache.bytesFor(imageUrl),
    ]);

    expect(both.first, imageBytes);
    expect(both.last, imageBytes);
    expect(served.requests, hasLength(1));
  });

  test('a refusal returns null and writes nothing', () async {
    final served = cacheServing(const {});

    expect(await served.cache.bytesFor(imageUrl), isNull);
    expect(await filesOnDisk(), isEmpty);
  });

  test('an empty body returns null and writes nothing', () async {
    final served = cacheServing({imageUrl: Uint8List(0)});

    expect(await served.cache.bytesFor(imageUrl), isNull);
    expect(await filesOnDisk(), isEmpty);
  });

  test('a transport failure returns null', () async {
    final cache = RemoteImageCache(
      directoryProvider: () async => dir,
      client: MockClient((_) => Future.error(const SocketException('x'))),
    );

    expect(await cache.bytesFor(imageUrl), isNull);
    expect(await filesOnDisk(), isEmpty);
  });

  test('an unparseable href returns null instead of throwing', () async {
    final served = cacheServing(const {});

    expect(await served.cache.bytesFor('::::not a uri'), isNull);
    expect(served.requests, isEmpty);
    expect(await filesOnDisk(), isEmpty);
  });

  test('past the ceiling, the least recently read image goes first', () async {
    // Three 2,000-byte bodies in a 5,000-byte cache: the third write pushes
    // the total to 6,000, and one file has to go.
    final bodies = {
      for (var i = 0; i < 3; i++)
        'https://example.com/catalog/$i/cover.jpg': Uint8List(2000),
    };
    final urls = bodies.keys.toList();
    final served = cacheServing(bodies, maxBytes: 5000);

    await served.cache.bytesFor(urls[0]);
    await served.cache.bytesFor(urls[1]);
    // Reading the oldest is what makes it recent again, so the middle one is
    // now the least recently read.
    await served.cache.bytesFor(urls[0]);
    await served.cache.bytesFor(urls[2]);

    expect(await filesOnDisk(), hasLength(2));
    // Proven by request count, not by file name: the two survivors answer
    // from disk, the evicted one is fetched again.
    await served.cache.bytesFor(urls[0]);
    await served.cache.bytesFor(urls[2]);
    expect(served.requests, hasLength(3));
    await served.cache.bytesFor(urls[1]);
    expect(served.requests, hasLength(4));
  });
}
