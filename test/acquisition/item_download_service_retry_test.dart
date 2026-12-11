// Ported from fablum's `book_download_service_retry_and_formats_test.dart`,
// all 8 cases. The four format cases assert against the injected
// `DownloadAcceptance` fixture instead of the donor's app-owned
// `SupportedFormat` table.
import 'dart:async';
import 'dart:io';

import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

import 'download_harness.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  late Directory temporaryDir;
  late DownloadHarness h;

  setUp(() {
    temporaryDir = Directory.systemTemp.createTempSync('carina_download_');
    h = DownloadHarness(temporaryDir: temporaryDir);
  });

  tearDown(() {
    if (temporaryDir.existsSync()) temporaryDir.deleteSync(recursive: true);
  });

  test('retries a transient ClientException and succeeds', () async {
    var headAttempts = 0;
    h.client.onHead = (_) async {
      headAttempts++;
      if (headAttempts == 1) throw ClientException('Bad file descriptor');
      return StreamedResponse(
        const Stream<List<int>>.empty(),
        200,
        headers: const {'content-type': 'application/epub+zip'},
      );
    };
    h.getAnswers(epubBody());

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isTrue);
    expect(headAttempts, 2);
  });

  test('fails after the last attempt', () async {
    h.client.onHead = (_) async => throw ClientException('Bad file descriptor');

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('Download failed'));
  });

  test('retries a SocketException', () async {
    h.client.onHead = (_) async =>
        throw const SocketException('Connection refused');

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('Download failed'));
  });

  test('retries a TimeoutException', () async {
    h.client.onHead = (_) async => throw TimeoutException('Timed out');

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('Download failed'));
  });

  test('accepts a MIME type the app declared', () async {
    h
      ..headAnswers(
        headers: const {'content-type': 'application/audiobook+zip'},
      )
      ..getAnswers(epubBody(padding: 500));

    final result = await h.service.download(
      'https://example.com/story.audiobook',
    );

    expect(result.success, isTrue);
  });

  test('rejects a MIME type the app did not declare', () async {
    h.headAnswers(
      headers: const {'content-type': 'application/vnd.comicbook+zip'},
    );

    final result = await h.service.download('https://example.com/comic.cbz');

    expect(result.success, isFalse);
    expect(result.error, contains('Unsupported file type'));
  });

  test('rejects a second undeclared MIME type', () async {
    h.headAnswers(headers: const {'content-type': 'application/divina+zip'});

    final result = await h.service.download('https://example.com/story.divina');

    expect(result.success, isFalse);
    expect(result.error, contains('Unsupported file type'));
  });

  test('takes the extension from the URL path when no type is sent', () async {
    h
      ..headAnswers(headers: const {'content-length': '104'})
      ..getAnswers(epubBody());

    final result = await h.service.download('https://example.com/my-item.epub');

    expect(result.success, isTrue);
  });
}
