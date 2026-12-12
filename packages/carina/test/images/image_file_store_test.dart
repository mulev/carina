import 'dart:io';

import 'package:carina/images.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The on-disk layout of a stored image: where the file lands, what the
/// returned relative path says, and what happens when the stem repeats.
void main() {
  late Directory docsDir;

  setUp(() async {
    docsDir = await Directory.systemTemp.createTemp('image_file_store_test');
  });

  tearDown(() async {
    if (await docsDir.exists()) {
      await docsDir.delete(recursive: true);
    }
  });

  group('saveImageBytes', () {
    test(
      'writes the bytes to covers/{stem}.jpg and returns the relative path',
      () async {
        final relativePath = await saveImageBytes(
          bytes: const [1, 2, 3, 4],
          appDocumentsPath: docsDir.path,
          stem: '123_item',
        );

        expect(relativePath, p.join(defaultImageDirName, '123_item.jpg'));
        expect(
          await File(p.join(docsDir.path, relativePath)).readAsBytes(),
          const [1, 2, 3, 4],
        );
      },
    );

    test('creates the image directory when it does not exist', () async {
      expect(
        await Directory(p.join(docsDir.path, defaultImageDirName)).exists(),
        isFalse,
      );

      await saveImageBytes(
        bytes: const [9],
        appDocumentsPath: docsDir.path,
        stem: 'first',
      );

      expect(
        await Directory(p.join(docsDir.path, defaultImageDirName)).exists(),
        isTrue,
      );
    });

    test('succeeds when the image directory already exists', () async {
      final first = await saveImageBytes(
        bytes: const [1],
        appDocumentsPath: docsDir.path,
        stem: 'one',
      );
      final second = await saveImageBytes(
        bytes: const [2],
        appDocumentsPath: docsDir.path,
        stem: 'two',
      );

      expect(await File(p.join(docsDir.path, first)).exists(), isTrue);
      expect(await File(p.join(docsDir.path, second)).exists(), isTrue);
    });

    test('reusing a stem overwrites the previous file', () async {
      await saveImageBytes(
        bytes: const [1, 1, 1],
        appDocumentsPath: docsDir.path,
        stem: 'abc_item',
      );
      final relativePath = await saveImageBytes(
        bytes: const [2, 2],
        appDocumentsPath: docsDir.path,
        stem: 'abc_item',
      );

      expect(
        await File(p.join(docsDir.path, relativePath)).readAsBytes(),
        const [2, 2],
      );
      expect(
        Directory(p.join(docsDir.path, defaultImageDirName)).listSync(),
        hasLength(1),
      );
    });

    test('empty bytes still write an empty file', () async {
      final relativePath = await saveImageBytes(
        bytes: const [],
        appDocumentsPath: docsDir.path,
        stem: 'empty',
      );

      final file = File(p.join(docsDir.path, relativePath));
      expect(await file.exists(), isTrue);
      expect(await file.length(), 0);
    });

    test('a caller-supplied directory replaces the default', () async {
      final relativePath = await saveImageBytes(
        bytes: const [7],
        appDocumentsPath: docsDir.path,
        stem: 'elsewhere',
        directory: 'artwork',
      );

      expect(relativePath, p.join('artwork', 'elsewhere.jpg'));
      expect(await File(p.join(docsDir.path, relativePath)).exists(), isTrue);
    });
  });

  group('timestampedImageStem', () {
    test('prefixes the label with a millisecond timestamp', () {
      expect(
        timestampedImageStem('mylabel'),
        matches(RegExp(r'^\d+_mylabel$')),
      );
    });
  });
}
