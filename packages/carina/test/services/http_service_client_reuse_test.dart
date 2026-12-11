import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a consuming app would pass to [HttpService.configure].
const _testUserAgent = 'CarinaTest/1.0 (+https://example.test/)';

/// An `HttpClient` that counts the requests opened through it, so the suite can
/// see whether the configured service built one transport or several.
class _TrackingHttpClient extends Fake implements HttpClient {
  final List<_TrackingHttpClientRequest> requests = [];
  int closeCount = 0;

  @override
  int? maxConnectionsPerHost;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final request = _TrackingHttpClientRequest(method: method, url: url);
    requests.add(request);
    return request;
  }

  @override
  void close({bool force = false}) {
    closeCount++;
  }
}

class _TrackingHttpClientRequest extends Fake implements HttpClientRequest {
  _TrackingHttpClientRequest({required this.method, required this.url});

  @override
  final String method;
  final Uri url;

  @override
  final HttpHeaders headers = _TrackingHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  Future<HttpClientResponse> close() async => _TrackingHttpClientResponse();
}

class _TrackingHttpClientResponse extends Fake implements HttpClientResponse {
  @override
  final HttpHeaders headers = _TrackingHttpHeaders.response();

  @override
  int get statusCode => 200;

  @override
  int get contentLength => 2;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => true;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.fromIterable([utf8.encode('OK')]).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}

class _TrackingHttpHeaders extends Fake implements HttpHeaders {
  _TrackingHttpHeaders([Map<String, List<String>>? values])
    : _values = values ?? <String, List<String>>{};

  _TrackingHttpHeaders.response()
    : _values = {
        'content-type': ['text/plain; charset=utf-8'],
      };

  final Map<String, List<String>> _values;

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = [value.toString()];
  }

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _values.forEach(action);
  }
}

/// The client a service builds for *itself* — the one path no injected client
/// can exercise, which is why it needs `HttpOverrides` and its own file.
void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);
  tearDown(HttpService.resetForTesting);

  test('the configured service reuses one internal client', () async {
    final createdClients = <_TrackingHttpClient>[];

    await HttpOverrides.runZoned(
      () async {
        // Inside the zone: the persistent client is built when the service is
        // constructed, so configuring outside it would escape the override.
        HttpService.configure(userAgent: _testUserAgent);

        final firstResponse = await HttpService.instance.get(
          Uri.parse('http://example.com/feed'),
        );
        final secondResponse = await HttpService.instance.get(
          Uri.parse('http://example.com/feed'),
        );

        expect(firstResponse.statusCode, 200);
        expect(secondResponse.statusCode, 200);
        expect(createdClients, hasLength(1));
        expect(createdClients.single.closeCount, 0);
      },
      createHttpClient: (_) {
        final client = _TrackingHttpClient();
        createdClients.add(client);
        return client;
      },
    );
  });
}
