import 'dart:convert';
import 'dart:typed_data';

import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/images.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../images/image_fixtures.dart';

void main() {
  group('ItemRowCover', () {
    Widget wrap(Widget child) => MaterialApp(
      theme: CarinaTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );

    // Two distinct cover-sized PNG payloads, so a cover swap is observable.
    // Cover sized on purpose: an icon-sized data URI draws the placeholder
    // instead, which `item_row_cover_sizing_test.dart` pins.
    String dataUriOf(Uint8List bytes) =>
        'data:image/png;base64,${base64Encode(bytes)}';
    final pixelA = dataUriOf(pngBytes(width: 64, height: 64));
    final pixelB = dataUriOf(pngBytes(width: 65, height: 64));

    // ItemRowCover.defaultHeight (80) at the pinned device pixel ratio of 2.
    const expectedCacheHeight = 160;

    void pinDevicePixelRatio(WidgetTester tester) {
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
    }

    ImageProvider<Object> innerProviderOf(WidgetTester tester) {
      final resized =
          tester.widget<Image>(find.byType(Image)).image as ResizeImage;
      expect(resized.height, expectedCacheHeight);
      return resized.imageProvider;
    }

    testWidgets('renders generated art when no cover is given', (tester) async {
      await tester.pumpWidget(wrap(const ItemRowCover(title: 'Ulysses')));

      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('renders generated art for an explicit generated cover', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowCover(title: 'Ulysses', cover: CoverSource.generated()),
        ),
      );

      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('renders folder icon for a navigation row without a cover', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const ItemRowCover(title: 'Ulysses', isNavigation: true)),
      );

      expect(find.byIcon(Icons.folder), findsOneWidget);
    });

    testWidgets('renders a network image for a network cover', (tester) async {
      await tester.pumpWidget(
        wrap(
          ItemRowCover(
            title: 'Ulysses',
            cover: const CoverSource.network('https://example.com/cover.jpg'),
            imageCache: RemoteImageCache(client: MockClient(_never)),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('renders generated art when a remote cover has no cache', (
      tester,
    ) async {
      // Carina ships no app-wide cache: the bytes a remote cover needs come
      // from the cache its caller passes, and without one there is nothing to
      // draw from.
      await tester.pumpWidget(
        wrap(
          const ItemRowCover(
            title: 'Ulysses',
            cover: CoverSource.network('https://example.com/cover.jpg'),
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('renders a memory image for a data URI cover', (tester) async {
      await tester.pumpWidget(
        wrap(
          ItemRowCover(title: 'Ulysses', cover: CoverSource.network(pixelA)),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as ResizeImage).imageProvider, isA<MemoryImage>());
    });

    testWidgets('falls back to generated art when a data URI is invalid', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowCover(
            title: 'Ulysses',
            cover: CoverSource.network('data:image/png;base64,%%%'),
          ),
        ),
      );

      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('memory image errorBuilder falls back to generated art', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ItemRowCover(title: 'Ulysses', cover: CoverSource.network(pixelA)),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      final fallback = image.errorBuilder!(
        tester.element(find.byType(Image)),
        Exception('decode failed'),
        StackTrace.current,
      );

      await tester.pumpWidget(wrap(fallback));

      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('falls back when a data URI has no data payload', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowCover(
            title: 'Ulysses',
            cover: CoverSource.network('data:image/png'),
          ),
        ),
      );

      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('falls back to generated art when an asset fails to load', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowCover(
            title: 'Ulysses',
            cover: CoverSource.asset('assets/does_not_exist.png'),
          ),
        ),
      );
      await tester.pump();
      tester.takeException();

      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('network image errorBuilder falls back to generated art', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ItemRowCover(
            title: 'Ulysses',
            cover: const CoverSource.network('https://example.com/cover.jpg'),
            imageCache: RemoteImageCache(client: MockClient(_never)),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      final fallback = image.errorBuilder!(
        tester.element(find.byType(Image)),
        Exception('network failed'),
        StackTrace.current,
      );

      await tester.pumpWidget(wrap(fallback));

      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });

    testWidgets('has correct dimensions', (tester) async {
      expect(ItemRowCover.defaultWidth, 60);
      expect(ItemRowCover.defaultHeight, 80);
    });

    testWidgets('draws at the size it is given', (tester) async {
      await tester.pumpWidget(
        wrap(const ItemRowCover(title: 'Ulysses', width: 120, height: 160)),
      );

      expect(
        tester.getSize(find.byType(GeneratedCoverArt)),
        const Size(120, 160),
      );
    });

    testWidgets('asset cover decodes for the 60x80 slot', (tester) async {
      pinDevicePixelRatio(tester);

      await tester.pumpWidget(
        wrap(
          const ItemRowCover(
            title: 'Ulysses',
            cover: CoverSource.asset('assets/does_not_exist.png'),
          ),
        ),
      );
      await tester.pump();
      tester.takeException();

      expect(innerProviderOf(tester), isA<AssetImage>());
    });

    testWidgets('data URI cover decodes for the 60x80 slot', (tester) async {
      pinDevicePixelRatio(tester);

      await tester.pumpWidget(
        wrap(
          ItemRowCover(title: 'Ulysses', cover: CoverSource.network(pixelA)),
        ),
      );

      expect(innerProviderOf(tester), isA<MemoryImage>());
    });

    testWidgets('network cover decodes for the 60x80 slot', (tester) async {
      pinDevicePixelRatio(tester);

      await tester.pumpWidget(
        wrap(
          ItemRowCover(
            title: 'Ulysses',
            cover: const CoverSource.network('https://example.com/cover.jpg'),
            imageCache: RemoteImageCache(client: MockClient(_never)),
          ),
        ),
      );

      // Never a NetworkImage: that one keeps no bytes, so every relaunch
      // fetches the row's cover again.
      expect(innerProviderOf(tester), isA<RemoteImage>());
    });

    // Persistence across launches is the cache's contract, pinned by
    // `test/images/remote_image_cache_test.dart`. What the row owes is this:
    // the provider it builds reads through the cache its caller handed over,
    // and nothing else.
    testWidgets('a remote cover reads through the caller\'s cache', (
      tester,
    ) async {
      pinDevicePixelRatio(tester);

      const coverUrl = 'https://example.com/catalog/22954/cover.medium.jpg';
      final cache = RemoteImageCache(client: MockClient(_never));

      await tester.pumpWidget(
        wrap(
          ItemRowCover(
            title: 'Ulysses',
            cover: const CoverSource.network(coverUrl),
            imageCache: cache,
          ),
        ),
      );

      final provider = innerProviderOf(tester) as RemoteImage;
      expect(provider.url, coverUrl);
      expect(provider.cache, same(cache));
    });

    testWidgets('data URI cover decodes once per URL, not once per build', (
      tester,
    ) async {
      pinDevicePixelRatio(tester);

      await tester.pumpWidget(
        wrap(
          ItemRowCover(title: 'Ulysses', cover: CoverSource.network(pixelA)),
        ),
      );
      final first = innerProviderOf(tester);

      // An equal-but-new widget instance drives didUpdateWidget and rebuilds.
      await tester.pumpWidget(
        wrap(
          ItemRowCover(title: 'Ulysses', cover: CoverSource.network(pixelA)),
        ),
      );
      final second = innerProviderOf(tester);

      expect(identical(second, first), isTrue);
    });

    testWidgets('changing the cover decodes the new data URI', (tester) async {
      pinDevicePixelRatio(tester);

      await tester.pumpWidget(
        wrap(
          ItemRowCover(title: 'Ulysses', cover: CoverSource.network(pixelA)),
        ),
      );
      final first = innerProviderOf(tester);

      await tester.pumpWidget(
        wrap(
          ItemRowCover(title: 'Ulysses', cover: CoverSource.network(pixelB)),
        ),
      );
      final second = innerProviderOf(tester);

      expect(second, isNot(equals(first)));
    });

    // Cover art is decoration. The row around it owns the item's name, so none
    // of the four priority branches may put a node — not even an unlabelled
    // image one — between the row's label and the reader.
    group('announces nothing', () {
      Future<SemanticsNode> probeAround(
        WidgetTester tester,
        ItemRowCover cover,
      ) async {
        await tester.pumpWidget(
          wrap(Semantics(container: true, label: 'probe', child: cover)),
        );
        return tester.getSemantics(find.byType(ItemRowCover));
      }

      testWidgets('the asset branch', (tester) async {
        final handle = tester.ensureSemantics();

        final node = await probeAround(
          tester,
          const ItemRowCover(
            title: 'Ulysses',
            cover: CoverSource.asset('assets/images/cover.png'),
          ),
        );

        expect(node, matchesSemantics(label: 'probe'));
        expect(node.childrenCount, 0);
        handle.dispose();
      });

      testWidgets('the network branch', (tester) async {
        final handle = tester.ensureSemantics();

        final node = await probeAround(
          tester,
          ItemRowCover(
            title: 'Ulysses',
            cover: const CoverSource.network('https://example.com/cover.jpg'),
            imageCache: RemoteImageCache(client: MockClient(_never)),
          ),
        );

        expect(node, matchesSemantics(label: 'probe'));
        expect(node.childrenCount, 0);
        handle.dispose();
      });

      testWidgets('the navigation branch', (tester) async {
        final handle = tester.ensureSemantics();

        final node = await probeAround(
          tester,
          const ItemRowCover(title: 'Ulysses', isNavigation: true),
        );

        expect(node, matchesSemantics(label: 'probe'));
        expect(node.childrenCount, 0);
        handle.dispose();
      });

      testWidgets('the generated-art branch', (tester) async {
        final handle = tester.ensureSemantics();

        final node = await probeAround(
          tester,
          const ItemRowCover(title: 'Ulysses'),
        );

        expect(node, matchesSemantics(label: 'probe'));
        expect(node.childrenCount, 0);
        handle.dispose();
      });
    });
  });
}

/// A client no request ever reaches: every network case here asserts on the
/// provider the row builds, never on bytes arriving.
Future<http.Response> _never(http.Request request) async =>
    http.Response('not fetched', 404);
