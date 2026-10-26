// Ported from fablum's `book_download_service_test.dart`. The four
// `DownloadProgress` arithmetic cases and the two progress-tracking ones do
// not reappear here: carina's `DownloadProgress` is Phase 7's, and
// `test/services/http_service_test.dart` already pins its arithmetic. The
// donor's magic-byte group asserted raw byte comparisons inline; in carina
// those bytes are the app's, so each case drives the injected
// `DownloadAcceptance.validateBytes` instead.
import 'dart:io';

import 'package:carina/acquisition.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

import 'download_harness.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  group('URL validation', () {
    late DownloadHarness h;

    setUp(() {
      h = DownloadHarness();
      h.client.onHead = (_) async =>
          throw const SocketException('Connection refused');
    });

    test('rejects URLs without a scheme', () async {
      final result = await h.service.download('example.com/item.epub');

      expect(result.success, isFalse);
      expect(result.error, contains('Invalid URL'));
    });

    test('rejects non-HTTP URLs', () async {
      final result = await h.service.download('ftp://example.com/item.epub');

      expect(result.success, isFalse);
      expect(result.error, contains('Invalid URL'));
    });

    test('accepts HTTP URLs', () async {
      final result = await h.service.download('http://example.com/item.epub');

      expect(result.success, isFalse);
      expect(result.error, isNot(contains('Invalid URL')));
    });

    test('accepts HTTPS URLs', () async {
      final result = await h.service.download('https://example.com/item.epub');

      expect(result.success, isFalse);
      expect(result.error, isNot(contains('Invalid URL')));
    });
  });

  group('ItemDownloadResult', () {
    test('a success carries the file path and no error', () {
      const result = ItemDownloadResult.success('/path/to/item.epub');

      expect(result.success, isTrue);
      expect(result.filePath, '/path/to/item.epub');
      expect(result.error, isNull);
    });

    test('a failure carries the error and no file path', () {
      const result = ItemDownloadResult.failure('Network error');

      expect(result.success, isFalse);
      expect(result.error, 'Network error');
      expect(result.filePath, isNull);
    });

    test('a success reports a non-null file path', () {
      const result = ItemDownloadResult.success('/test/path.pdf');

      expect(result.filePath, isNotNull);
    });

    test('a failure reports a non-null error', () {
      const result = ItemDownloadResult.failure('Test error');

      expect(result.error, isNotNull);
    });
  });

  group('File name generation', () {
    test('keeps the extension in the generated name', () {
      final name = ItemDownloadService.extractFileName(
        'http://example.com/item',
        '.epub',
      );

      expect(name, endsWith('.epub'));
    });

    test('truncates a very long URL-derived name', () {
      final name = ItemDownloadService.extractFileName(
        'http://example.com/${'A' * 300}.epub',
        '.epub',
      );

      expect(name.length, lessThan(255));
    });

    test('keeps a short name intact', () {
      final name = ItemDownloadService.extractFileName(
        'http://example.com/my-item',
        '.epub',
      );

      expect(name, contains('my-item'));
      expect(name, endsWith('.epub'));
    });

    test('truncates an escaped catalogue URL to a usable name', () {
      const escaped =
          'http://example.com/Juf%20Braaksel%20en%20het%20meesterbrein'
          '%20%28Dutch%20Edition%29%20--%20Carry%20Slee%3B%20Iris%20Boter'
          '%20--%20Juf%20Braaksel%2C%202%2C%201%2C%20C%202019%20--'
          '%20Overamstel%20Uitgevers%20bv%20--%202097890488508840'
          '%20--%20c4e8e87c70b5aa7649ae39899732c77d.epub';

      final name = ItemDownloadService.extractFileName(escaped, '.epub');

      expect(name.length, lessThan(255));
      expect(name, endsWith('.epub'));
    });

    test('falls back to a generic name for an empty path', () {
      final name = ItemDownloadService.extractFileName(
        'http://example.com/',
        '.epub',
      );

      expect(name, contains('download'));
      expect(name, endsWith('.epub'));
    });
  });

  group('Acceptance byte validation', () {
    bool accepts(String extension, List<int> head) =>
        testAcceptance.validateBytes!(extension, head);

    test('accepts a PDF head', () {
      expect(accepts('.pdf', pdfBody()), isTrue);
    });

    test('accepts a ZIP-signature head', () {
      expect(accepts('.epub', epubBody()), isTrue);
    });

    test('rejects a PDF head without the signature', () {
      expect(accepts('.pdf', invalidBody()), isFalse);
    });

    test('rejects a ZIP head without the signature', () {
      expect(accepts('.epub', invalidBody()), isFalse);
    });

    test('rejects a head too short to carry a signature', () {
      expect(accepts('.epub', [0x50, 0x4B]), isFalse);
    });

    test('rejects an empty head', () {
      expect(accepts('.epub', const []), isFalse);
    });

    test('an acceptance with no byte check accepts anything it downloads', () {
      const open = DownloadAcceptance(extensions: {'.epub'});

      expect(open.validateBytes, isNull);
    });
  });
}
