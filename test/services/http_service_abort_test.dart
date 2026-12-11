import 'dart:async';

import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// What a consuming app would pass to [HttpService.configure].
const _testUserAgent = 'CarinaTest/1.0 (+https://example.test/)';

/// Captures the request and answers only when its abort trigger fires — the one
/// `IOClient` behaviour that matters here (`io_client.dart:141-150`), and the
/// one a handler-driven fake client does not have.
class _AbortHonouringClient extends http.BaseClient {
  final requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    final completer = Completer<http.StreamedResponse>();
    if (request case http.Abortable(:final abortTrigger?)) {
      abortTrigger.whenComplete(
        () =>
            completer.completeError(http.RequestAbortedException(request.url)),
      );
    }
    return completer.future;
  }
}

/// Delivers headers immediately, then a body that never arrives.
class _HeadersThenHangingClient extends http.BaseClient {
  final requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    return http.StreamedResponse(
      StreamController<List<int>>().stream, // never emits, never closes
      200,
    );
  }
}

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  group('HttpService deadline cancellation', () {
    test('get arms an abort trigger that fires at the deadline', () {
      fakeAsync((async) {
        final client = _AbortHonouringClient();
        final service = HttpService(
          userAgent: _testUserAgent,
          httpClient: client,
        );

        Object? caught;
        service
            .get(
              Uri.parse('http://example.com/feed'),
              timeout: const Duration(seconds: 20),
              maxAttempts: 1,
            )
            .then(
              (_) {},
              onError: (Object e) {
                caught = e;
              },
            );

        async.elapse(const Duration(seconds: 19));
        final request = client.requests.single as http.AbortableRequest;
        var triggered = false;
        request.abortTrigger!.then((_) => triggered = true);
        expect(triggered, isFalse);
        expect(caught, isNull);

        async.elapse(const Duration(seconds: 2));

        expect(triggered, isTrue);
        expect(caught, isA<http.ClientException>());
        // The retry wrapper's own exhaustion error, i.e. the abort was
        // classified as a transient timeout — not rethrown as
        // RequestAbortedException.
        expect(caught, isNot(isA<http.RequestAbortedException>()));
        expect(
          (caught! as http.ClientException).message,
          contains('after 1 attempts'),
        );
      });
    });

    test('head surfaces the deadline as TimeoutException', () {
      fakeAsync((async) {
        final client = _AbortHonouringClient();
        final service = HttpService(
          userAgent: _testUserAgent,
          httpClient: client,
        );

        Object? caught;
        service
            .head(
              Uri.parse('http://example.com/book.epub'),
              timeout: const Duration(seconds: 20),
            )
            .then(
              (_) {},
              onError: (Object e) {
                caught = e;
              },
            );

        async.elapse(const Duration(seconds: 19));
        expect(caught, isNull);
        expect(client.requests.single, isA<http.AbortableRequest>());

        async.elapse(const Duration(seconds: 2));

        expect(caught, isA<TimeoutException>());
        expect(caught, isNot(isA<http.RequestAbortedException>()));
      });
    });

    test('getStreamed leaves the body phase unbounded', () {
      fakeAsync((async) {
        final client = _HeadersThenHangingClient();
        final service = HttpService(
          userAgent: _testUserAgent,
          httpClient: client,
        );

        Object? caught;
        service
            .getStreamed<void>(
              Uri.parse('http://example.com/book.epub'),
              timeout: const Duration(seconds: 20),
              handler: (response) => response.stream.drain<void>(),
            )
            .then(
              (_) {},
              onError: (Object e) {
                caught = e;
              },
            );

        async.flushMicrotasks();
        final request = client.requests.single as http.AbortableRequest;
        var triggered = false;
        request.abortTrigger!.then((_) => triggered = true);

        async.elapse(const Duration(minutes: 5));

        expect(triggered, isFalse);
        expect(caught, isNull);
      });
    });

    test('retry path spends every attempt, each with its own trigger', () {
      fakeAsync((async) {
        final client = _AbortHonouringClient();
        final service = HttpService(
          userAgent: _testUserAgent,
          httpClient: client,
        );

        Object? caught;
        service
            .get(
              Uri.parse('http://example.com/feed'),
              timeout: const Duration(seconds: 20),
              maxAttempts: 3,
            )
            .then(
              (_) {},
              onError: (Object e) {
                caught = e;
              },
            );

        // Three 20 s deadlines plus the 250 ms and 500 ms backoffs.
        async.elapse(const Duration(seconds: 61));

        expect(client.requests, hasLength(3));
        for (final request in client.requests) {
          var triggered = false;
          (request as http.AbortableRequest).abortTrigger!.then(
            (_) => triggered = true,
          );
          async.flushMicrotasks();
          expect(triggered, isTrue);
        }

        expect(caught, isA<http.ClientException>());
        expect(caught, isNot(isA<http.RequestAbortedException>()));
        expect(
          (caught! as http.ClientException).message,
          contains('after 3 attempts'),
        );
      });
    });
  });
}
