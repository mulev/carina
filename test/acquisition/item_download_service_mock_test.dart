// Ported from fablum's `book_download_service_mock_test.dart`, all 8 cases.
// The magic-byte fixtures moved into the injected `validateBytes`, which is
// where an app's format knowledge lives now.
import 'dart:io';

import 'package:carina/services.dart';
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

  test('fails when the HEAD probe is not 200', () async {
    h.headAnswers(status: 404);

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('404'));
  });

  test('fails for a file type the app does not accept', () async {
    h.headAnswers(headers: const {'content-type': 'text/html'});

    final result = await h.service.download('https://example.com/page.html');

    expect(result.success, isFalse);
    expect(result.error, contains('Unsupported file type'));
  });

  test('fails when the streamed GET is not 200', () async {
    h
      ..headAnswers(headers: const {'content-type': 'application/epub+zip'})
      ..getAnswers(const [], status: 403);

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('403'));
  });

  test('fails when the transfer throws something unexpected', () async {
    h.headAnswers(headers: const {'content-type': 'application/epub+zip'});
    h.client.onGet = (_) async => throw StateError('boom');

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('boom'));
  });

  test('downloads an accepted file and reports progress', () async {
    final body = epubBody(padding: 500);
    h
      ..headAnswers(
        headers: {
          'content-type': 'application/epub+zip',
          'content-length': body.length.toString(),
        },
      )
      ..getAnswers(body);

    final progress = <DownloadProgress>[];
    final result = await h.service.download(
      'https://example.com/item.epub',
      onProgress: progress.add,
    );

    expect(result.success, isTrue);
    expect(result.filePath, isNotNull);
    expect(progress, isNotEmpty);
    expect(progress.last.downloaded, body.length);
    expect(File(result.filePath!).existsSync(), isTrue);
  });

  test('downloads a second accepted format', () async {
    final body = pdfBody(padding: 500);
    h
      ..headAnswers(
        headers: {
          'content-type': 'application/pdf',
          'content-length': body.length.toString(),
        },
      )
      ..getAnswers(body);

    final result = await h.service.download('https://example.com/item.pdf');

    expect(result.success, isTrue);
    expect(result.filePath, isNotNull);
  });

  test('fails and deletes a file the byte check rejects', () async {
    h
      ..headAnswers(headers: const {'content-type': 'application/epub+zip'})
      ..getAnswers(invalidBody(padding: 500));

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('not a valid'));
    expect(temporaryDir.listSync(), isEmpty);
  });

  test('fails and deletes an empty download', () async {
    h
      ..headAnswers(headers: const {'content-type': 'application/epub+zip'})
      ..getAnswers(const []);

    final result = await h.service.download('https://example.com/item.epub');

    expect(result.success, isFalse);
    expect(result.error, contains('empty'));
    expect(temporaryDir.listSync(), isEmpty);
  });
}
