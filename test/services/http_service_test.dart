import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// What a consuming app would pass to [HttpService.configure].
const _testUserAgent = 'CarinaTest/1.0 (+https://example.test/)';

/// Records every request it is handed and answers from [_respond].
///
/// Replaces the donor's generated `MockClient`: carina fakes `http.Client` with
/// the client classes the http package already ships, so no suite in this
/// facet needs code generation.
class _RecordingClient extends http.BaseClient {
  _RecordingClient(this._respond);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  _respond;

  final requests = <http.BaseRequest>[];
  int closeCount = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    return _respond(request);
  }

  @override
  void close() => closeCount++;
}

http.StreamedResponse _okResponse() =>
    http.StreamedResponse(Stream.value(utf8.encode('OK')), 200);

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);
  tearDown(HttpService.resetForTesting);

  group('HttpService', () {
    late _RecordingClient client;
    late HttpService service;

    setUp(() {
      client = _RecordingClient((_) async => _okResponse());
      service = HttpService(userAgent: _testUserAgent, httpClient: client);
    });

    group('get', () {
      test('sends request with default headers', () async {
        await service.get(Uri.parse('http://example.com/feed'));

        final request = client.requests.single;
        expect(request.method, 'GET');
        expect(request.url, Uri.parse('http://example.com/feed'));
        expect(request.headers, containsPair('User-Agent', _testUserAgent));
      });

      test('merges caller headers with defaults', () async {
        await service.get(
          Uri.parse('http://example.com/feed'),
          headers: {'Accept': 'application/xml'},
        );

        expect(
          client.requests.single.headers,
          allOf(
            containsPair('User-Agent', _testUserAgent),
            containsPair('Accept', 'application/xml'),
          ),
        );
      });

      test('retries on SocketException and succeeds', () async {
        var attempts = 0;
        client = _RecordingClient((_) async {
          attempts++;
          if (attempts < 2) {
            throw const SocketException('Connection refused');
          }
          return _okResponse();
        });
        service = HttpService(userAgent: _testUserAgent, httpClient: client);

        final response = await service.get(
          Uri.parse('http://example.com/feed'),
          maxAttempts: 3,
        );

        expect(response.statusCode, 200);
        expect(attempts, 2);
      });

      test('retries on TimeoutException and succeeds', () async {
        var attempts = 0;
        client = _RecordingClient((_) async {
          attempts++;
          if (attempts < 2) {
            throw TimeoutException('Timed out');
          }
          return _okResponse();
        });
        service = HttpService(userAgent: _testUserAgent, httpClient: client);

        final response = await service.get(
          Uri.parse('http://example.com/feed'),
          maxAttempts: 3,
        );

        expect(response.statusCode, 200);
        expect(attempts, 2);
      });

      test('retries on ClientException and succeeds', () async {
        var attempts = 0;
        client = _RecordingClient((_) async {
          attempts++;
          if (attempts < 3) {
            throw http.ClientException('Bad file descriptor');
          }
          return _okResponse();
        });
        service = HttpService(userAgent: _testUserAgent, httpClient: client);

        final response = await service.get(
          Uri.parse('http://example.com/feed'),
          maxAttempts: 3,
        );

        expect(response.statusCode, 200);
        expect(attempts, 3);
      });

      test('throws after max retries with ClientException', () async {
        service = HttpService(
          userAgent: _testUserAgent,
          httpClient: _RecordingClient(
            (_) async => throw http.ClientException('Connection reset'),
          ),
        );

        await expectLater(
          service.get(Uri.parse('http://example.com/feed'), maxAttempts: 2),
          throwsA(isA<http.ClientException>()),
        );
      });

      test('throws after max retries with SocketException', () async {
        service = HttpService(
          userAgent: _testUserAgent,
          httpClient: _RecordingClient(
            (_) async => throw const SocketException('No route to host'),
          ),
        );

        await expectLater(
          service.get(Uri.parse('http://example.com/feed'), maxAttempts: 2),
          throwsA(isA<http.ClientException>()),
        );
      });

      test('does not close injected client', () async {
        await service.get(Uri.parse('http://example.com/feed'));

        expect(client.closeCount, 0);
      });
    });

    group('head', () {
      setUp(() {
        client = _RecordingClient(
          (_) async => http.StreamedResponse(
            const Stream.empty(),
            200,
            headers: {'content-type': 'application/epub+zip'},
          ),
        );
        service = HttpService(userAgent: _testUserAgent, httpClient: client);
      });

      test('sends HEAD request with redirect following', () async {
        final response = await service.head(
          Uri.parse('http://example.com/book.epub'),
        );

        expect(response.statusCode, 200);

        final request = client.requests.first;
        expect(request.method, 'HEAD');
        expect(request.url, Uri.parse('http://example.com/book.epub'));
        expect(request.followRedirects, isTrue);
      });

      test('includes User-Agent header', () async {
        await service.head(Uri.parse('http://example.com/book.epub'));

        expect(client.requests.first.headers['User-Agent'], _testUserAgent);
      });

      test('does not close injected client', () async {
        await service.head(Uri.parse('http://example.com/book.epub'));

        expect(client.closeCount, 0);
      });
    });

    group('getStreamed', () {
      test('sends GET request with redirect following', () async {
        final testBytes = [0x50, 0x4B, 0x03, 0x04];
        client = _RecordingClient(
          (_) async => http.StreamedResponse(
            Stream.value(testBytes),
            200,
            headers: {'content-length': '4'},
          ),
        );
        service = HttpService(userAgent: _testUserAgent, httpClient: client);

        final result = await service.getStreamed<List<int>>(
          Uri.parse('http://example.com/book.epub'),
          handler: (response) async {
            final chunks = <int>[];
            await for (final chunk in response.stream) {
              chunks.addAll(chunk);
            }
            return chunks;
          },
        );

        expect(result, testBytes);
        expect(client.requests.first.method, 'GET');
      });

      test('handler receives the streamed response', () async {
        client = _RecordingClient(
          (_) async => http.StreamedResponse(Stream.value([1, 2, 3]), 200),
        );
        service = HttpService(userAgent: _testUserAgent, httpClient: client);

        final statusCode = await service.getStreamed<int>(
          Uri.parse('http://example.com/book.epub'),
          handler: (response) async => response.statusCode,
        );

        expect(statusCode, 200);
      });

      test('does not close injected client', () async {
        client = _RecordingClient(
          (_) async => http.StreamedResponse(Stream.value([1, 2, 3]), 200),
        );
        service = HttpService(userAgent: _testUserAgent, httpClient: client);

        await service.getStreamed<void>(
          Uri.parse('http://example.com/book.epub'),
          handler: (response) => response.stream.drain<void>(),
        );

        expect(client.closeCount, 0);
      });
    });

    group('DownloadProgress', () {
      test('calculates percentage correctly', () {
        expect(DownloadProgress(500, 1000).percentage, 0.5);
        expect(DownloadProgress(250, 1000).percentage, 0.25);
        expect(DownloadProgress(1000, 1000).percentage, 1.0);
      });

      test('handles zero total bytes', () {
        expect(DownloadProgress(0, 0).percentage, 0.0);
      });

      test('stores downloaded and total bytes', () {
        final progress = DownloadProgress(42, 100);
        expect(progress.downloaded, 42);
        expect(progress.total, 100);
      });
    });
  });
}
