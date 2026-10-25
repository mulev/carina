import 'dart:typed_data';

import 'package:carina/images.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'image_fixtures.dart';

/// Every branch of the re-encode is load-bearing: the palette and low-channel
/// convert, the alpha flatten onto white, and the averaged downscale. Each case
/// below fails differently when its branch is removed.
void main() {
  group('jpegImageBytes', () {
    test('a PNG comes back as JPEG', () {
      final result = jpegImageBytes(pngBytes(width: 120, height: 160));

      expect(result, isNotNull);
      expect(result!.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    });

    test('a source shorter than the cap keeps its dimensions', () {
      final result = jpegImageBytes(pngBytes(width: 120, height: 160));

      final decoded = img.decodeImage(result!)!;
      expect(decoded.width, 120);
      expect(decoded.height, 160);
    });

    test(
      // round(1600 × 2048 / 2400) = round(1365.333…) = 1365
      'a 1600x2400 source comes back 2048 px tall, aspect ratio preserved',
      () {
        final result = jpegImageBytes(pngBytes(width: 1600, height: 2400));

        final decoded = img.decodeImage(result!)!;
        expect(decoded.height, 2048);
        expect(decoded.width, 1365);
      },
    );

    test('a source exactly 2048 px tall is not resized', () {
      final result = jpegImageBytes(pngBytes(width: 1024, height: 2048));

      final decoded = img.decodeImage(result!)!;
      expect(decoded.width, 1024);
      expect(decoded.height, 2048);
    });

    test('a downscale averages rather than point-samples', () {
      // Even rows black, odd rows white. dy = 16 / 8 = 2, so destination row y
      // averages source rows 2y and 2y + 1 — one black, one white — giving
      // 127.5 on every channel. Interpolation.nearest would take row 2y only,
      // always black.
      final image = img.Image(width: 8, height: 16);
      for (var y = 0; y < 16; y++) {
        final value = y.isEven ? 0 : 255;
        for (var x = 0; x < 8; x++) {
          image.setPixelRgb(x, y, value, value, value);
        }
      }

      final result = jpegImageBytes(img.encodePng(image), maxHeight: 8);

      final pixel = img.decodeImage(result!)!.getPixel(4, 4);
      expect(pixel.r, inInclusiveRange(100, 160));
      expect(pixel.g, inInclusiveRange(100, 160));
      expect(pixel.b, inInclusiveRange(100, 160));
    });

    test('JPEG bytes return null', () {
      expect(jpegImageBytes(jpegBytes(width: 8, height: 8)), isNull);
    });

    test('undecodable bytes return null', () {
      expect(jpegImageBytes(Uint8List.fromList(const [1, 2, 3, 4])), isNull);
    });

    test('empty bytes return null', () {
      expect(jpegImageBytes(Uint8List(0)), isNull);
    });

    test('a transparent region encodes white, not black', () {
      final image = img.Image(width: 32, height: 32, numChannels: 4);
      img.fill(image, color: img.ColorRgba8(200, 60, 60, 255));
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          image.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }

      final result = jpegImageBytes(img.encodePng(image));

      // JPEG is lossy, so > 200 rather than == 255. Un-flattened alpha reads ~0.
      final pixel = img.decodeImage(result!)!.getPixel(4, 4);
      expect(pixel.r, greaterThan(200));
      expect(pixel.g, greaterThan(200));
      expect(pixel.b, greaterThan(200));
    });

    test('a grayscale source encodes gray, not red', () {
      // A PNG with colour type 0 decodes to numChannels == 1, and a 1-channel
      // pixel answers 0 for g and b — so an un-normalised encode writes
      // (gray, 0, 0) and the image lands on disk dark red.
      final gray = img.Image(width: 24, height: 24, numChannels: 1);
      img.fill(gray, color: img.ColorUint8.rgb(150, 150, 150));

      final result = jpegImageBytes(img.encodePng(gray));

      final pixel = img.decodeImage(result!)!.getPixel(12, 12);
      expect(pixel.r, inInclusiveRange(130, 170));
      expect(pixel.g, inInclusiveRange(130, 170));
      expect(pixel.b, inInclusiveRange(130, 170));
    });

    test('a grayscale source with alpha encodes white where transparent', () {
      // 2 channels: the encoder's own alpha blend only runs for 4-channel
      // pixels, so this is the layout that proves the flatten step exists.
      final gray = img.Image(width: 32, height: 32, numChannels: 2);
      img.fill(gray, color: img.ColorUint8.rgba(40, 40, 40, 255));
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          gray.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }

      final result = jpegImageBytes(img.encodePng(gray));

      final pixel = img.decodeImage(result!)!.getPixel(4, 4);
      expect(pixel.r, greaterThan(200));
      expect(pixel.g, greaterThan(200));
      expect(pixel.b, greaterThan(200));
    });

    test('a palette source downscales by averaging', () {
      // copyResize forces Interpolation.nearest for palette images, so an
      // indexed source must be de-palettised before the resize or it is
      // point-sampled — the aliasing Interpolation.average exists to avoid.
      final stripes = img.Image(width: 8, height: 16);
      for (var y = 0; y < 16; y++) {
        final value = y.isEven ? 0 : 255;
        for (var x = 0; x < 8; x++) {
          stripes.setPixelRgb(x, y, value, value, value);
        }
      }
      final indexed = img.quantize(stripes, numberOfColors: 2);
      expect(indexed.hasPalette, isTrue);

      final result = jpegImageBytes(img.encodePng(indexed), maxHeight: 8);

      // dy = 16 / 8 = 2, so each destination row averages one black and one
      // white source row: 127.5 on every channel. Point sampling gives 0 or 255.
      final pixel = img.decodeImage(result!)!.getPixel(4, 4);
      expect(pixel.r, inInclusiveRange(100, 160));
      expect(pixel.g, inInclusiveRange(100, 160));
      expect(pixel.b, inInclusiveRange(100, 160));
    });
  });
}
