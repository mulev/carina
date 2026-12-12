import 'dart:io';

import 'package:carina/images.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'image_fixtures.dart';

/// What reaches disk is decodable small: the store normalises to JPEG on the
/// way in, so the `.jpg` extension is accurate rather than aspirational.
void main() {
  late Directory docsDir;

  setUp(() async {
    docsDir = await Directory.systemTemp.createTemp(
      'image_file_store_jpeg_test',
    );
  });

  tearDown(() async {
    if (await docsDir.exists()) {
      await docsDir.delete(recursive: true);
    }
  });

  group('saveImageBytes normalises to JPEG', () {
    test('a real PNG lands on disk as JPEG', () async {
      final png = pngBytes(width: 40, height: 60);

      final relativePath = await saveImageBytes(
        bytes: png,
        appDocumentsPath: docsDir.path,
        stem: 'png_source',
      );

      final written = await File(
        p.join(docsDir.path, relativePath),
      ).readAsBytes();
      expect(written.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
      expect(written, isNot(png));
    });

    test('a real JPEG lands byte-identical', () async {
      final jpeg = jpegBytes(width: 40, height: 60);

      final relativePath = await saveImageBytes(
        bytes: jpeg,
        appDocumentsPath: docsDir.path,
        stem: 'jpeg_source',
      );

      final written = await File(
        p.join(docsDir.path, relativePath),
      ).readAsBytes();
      expect(written, jpeg);
    });
  });
}
