import 'dart:typed_data';

import 'package:carina/images.dart';
import 'package:flutter_test/flutter_test.dart';

import 'image_fixtures.dart';

/// What counts as an image: [isAboveSizeFloor] reads a PNG or JPEG header and
/// tells real artwork from the site icon a catalog attaches to every row.
/// Nothing here decodes an image.
void main() {
  Uint8List bytesOf(String dataUri) =>
      Uri.parse(dataUri).data!.contentAsBytes();

  test('is false for the 22x22 icon a feed carries on every row', () {
    expect(isAboveSizeFloor(bytesOf(iconPngDataUri())), isFalse);
  });

  test('is true for a 200x300 jpeg', () {
    expect(isAboveSizeFloor(bytesOf(coverJpegDataUri())), isTrue);
  });

  test('is true for bytes it cannot measure', () {
    expect(isAboveSizeFloor(Uint8List.fromList([1, 2, 3])), isTrue);
  });
}
