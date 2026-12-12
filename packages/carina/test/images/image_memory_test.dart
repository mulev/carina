import 'dart:io';

import 'package:carina/images.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import 'image_fixtures.dart';

/// The write-side half of the memory contract, stated as a property: whatever
/// arrives, what lands on disk is a JPEG no taller than the cap, so it can be
/// unpacked small rather than whole.
void main() {
  test('a 1600x2400 source is capped at 2048 px tall', () {
    final result = jpegImageBytes(pngBytes(width: 1600, height: 2400));

    final decoded = img.decodeImage(result!)!;
    expect(decoded.height, 2048);
    expect(decoded.width, 1365);
  });

  test('a source already inside the cap is not resized', () {
    final result = jpegImageBytes(pngBytes(width: 1024, height: 2048));

    final decoded = img.decodeImage(result!)!;
    expect(decoded.width, 1024);
    expect(decoded.height, 2048);
  });

  test('PNG input reaches disk as JPEG', () async {
    final docsDir = await Directory.systemTemp.createTemp('image_memory_test');
    addTearDown(() => docsDir.delete(recursive: true));

    final relativePath = await saveImageBytes(
      bytes: pngBytes(width: 1600, height: 2400),
      appDocumentsPath: docsDir.path,
      stem: 'tall_source',
    );

    final written = await File(
      p.join(docsDir.path, relativePath),
    ).readAsBytes();
    expect(written.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
  });
}
