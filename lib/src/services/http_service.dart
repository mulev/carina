import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../utils/carina_logger.dart';

/// How far a download has got, for a progress indicator to render.
class DownloadProgress {
  /// Records [downloaded] bytes received out of [total] expected.
  DownloadProgress(this.downloaded, this.total);

  /// Bytes received so far.
  final int downloaded;

  /// Bytes the response said to expect, or 0 when it said nothing.
  final int total;

  /// Fraction received, 0 when the total is unknown — a server that sends no
  /// `content-length` must not produce a division by zero.
  double get percentage => total > 0 ? downloaded / total : 0;
}

/// Issues HTTP requests through one shared client under a deadline that
/// cancels the request rather than abandoning it.
///
/// An app installs its own service once, at startup:
///
/// ```dart
/// HttpService.configure(
///   userAgent: 'Komiro/1.4.0 (+https://example.app/; support@example.app)',
/// );
/// ```
class HttpService {
  /// Creates a service that signs every request with [userAgent].
  ///
  /// [userAgent] is required because carina cannot guess your app's identity
  /// and must not invent one. [httpClient] defaults to a persistent
  /// connection-pooling client; pass one in tests, and note that the service
  /// never closes a client it was given.
  HttpService({required this.userAgent, http.Client? httpClient})
    : _client = httpClient ?? _createPersistentClient();

  /// Carina's placeholder. **Every app must replace this.**
  ///
  /// Project Gutenberg's OPDS terms — and the terms of most public feeds —
  /// require a User-Agent naming the application and carrying a contact
  /// address. This string names carina, not your app: it exists only so a
  /// service reached before [configure] still sends something truthful, and
  /// shipping it makes your traffic unattributable and liable to be throttled
  /// or blocked.
  ///
  /// It carries no version on purpose. Carina's version is declared in
  /// `pubspec.yaml` and nowhere else; a version baked in here would be a
  /// second copy that goes stale at the next release, and the version a feed
  /// operator needs is the app's, which arrives whole through [configure].
  /// Pinned by `test/services/http_service_user_agent_test.dart`.
  static const String defaultUserAgent =
      'Carina (+https://github.com/mulev/carina)';

  /// Deadline for one request's headers phase.
  static const defaultTimeout = Duration(seconds: 30);

  /// How many times [get] sends before giving up.
  static const defaultMaxAttempts = 2;

  static HttpService? _configured;
  static HttpService? _testOverride;

  /// Installs the app's service. Call once, from startup, before any carina
  /// subsystem issues a request.
  static void configure({required String userAgent, http.Client? httpClient}) {
    _configured = HttpService(userAgent: userAgent, httpClient: httpClient);
  }

  /// App-wide client. Returns the test override when installed, else the
  /// configured service, else a service on [defaultUserAgent] — which warns,
  /// once, so a missing [configure] is loud in the log instead of silent on
  /// the wire. `_configured` is lazy, so with an override installed the
  /// persistent `IOClient` is never constructed.
  static HttpService get instance =>
      _testOverride ?? (_configured ??= _unconfiguredFallback());

  static HttpService _unconfiguredFallback() {
    CarinaLogger.warning(
      'used before HttpService.configure(); sending carina\'s placeholder '
      'User-Agent "$defaultUserAgent". Public feeds may throttle or block '
      'unattributable traffic.',
      channel: 'HTTP',
    );
    return HttpService(userAgent: defaultUserAgent);
  }

  /// Installs a replacement service for tests. Pass null to restore.
  @visibleForTesting
  static void setInstanceForTesting(HttpService? override) {
    _testOverride = override;
  }

  /// Restores the uninstalled state — no override, nothing configured.
  @visibleForTesting
  static void resetForTesting() {
    _testOverride = null;
    _configured = null;
  }

  static http.Client _createPersistentClient() {
    final ioClient = HttpClient()
      ..maxConnectionsPerHost = 6
      ..idleTimeout = const Duration(seconds: 30);
    return IOClient(ioClient);
  }

  /// The app's identity on the wire. Every request this service sends carries
  /// it.
  final String userAgent;

  final http.Client _client;

  Map<String, String> get _defaultHeaders => {'User-Agent': userAgent};

  /// Non-streamed GET with retry logic.
  ///
  /// Follows redirects, applies the default headers, and retries transient
  /// transport errors. [timeout] bounds each attempt, body included.
  Future<http.Response> get(
    Uri uri, {
    Map<String, String>? headers,
    Duration timeout = defaultTimeout,
    int maxAttempts = defaultMaxAttempts,
  }) => _fetchWithRetry(
    uri,
    headers: {..._defaultHeaders, ...?headers},
    timeout: timeout,
    maxAttempts: maxAttempts,
  );

  /// HEAD request with redirect following. Drains the body itself, since some
  /// servers answer a HEAD with data, and returns the response.
  ///
  /// [timeout] bounds the headers phase only.
  Future<http.StreamedResponse> head(
    Uri uri, {
    Duration timeout = defaultTimeout,
  }) => _sendWithDeadline<http.StreamedResponse>(
    'HEAD',
    uri,
    headers: _defaultHeaders,
    timeout: timeout,
    disarmOnHeaders: true,
    handle: (response) async {
      // Drain body — HEAD should be empty, but some servers send data
      await response.stream.drain<void>();
      return response;
    },
  );

  /// Streamed GET with redirect following. [handler] consumes the stream while
  /// the shared client stays open — the service never closes its client.
  ///
  /// [timeout] bounds the headers phase only, so a long download is never
  /// cancelled mid-transfer.
  Future<T> getStreamed<T>(
    Uri uri, {
    required Future<T> Function(http.StreamedResponse response) handler,
    Duration timeout = defaultTimeout,
  }) => _sendWithDeadline<T>(
    'GET',
    uri,
    headers: _defaultHeaders,
    timeout: timeout,
    disarmOnHeaders: true,
    handle: handler,
  );

  /// Sends one request under a deadline that *cancels* the underlying request
  /// instead of merely abandoning its future.
  ///
  /// The abort trigger stays armed while [handle] runs, so the deadline covers
  /// the body read for callers that read the body there — that is what makes
  /// the [get] budget honest. Callers whose body phase must stay unbounded
  /// ([head], [getStreamed]) pass [disarmOnHeaders], which cancels the timer as
  /// soon as `send()` resolves.
  Future<T> _sendWithDeadline<T>(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    required Duration timeout,
    required Future<T> Function(http.StreamedResponse response) handle,
    bool disarmOnHeaders = false,
  }) async {
    final abort = Completer<void>();
    final deadline = Timer(timeout, abort.complete);
    final request =
        http.AbortableRequest(method, uri, abortTrigger: abort.future)
          ..followRedirects = true
          ..maxRedirects = 10
          ..headers.addAll(headers);

    try {
      final response = await _client.send(request);
      if (disarmOnHeaders) deadline.cancel();
      return await handle(response);
    } on http.RequestAbortedException {
      // We own the only trigger, so an abort can only mean our deadline fired.
      // Surfacing TimeoutException keeps the retry classification in
      // [_fetchWithRetry] and at the call sites behaving as before.
      throw TimeoutException('Request timed out', timeout);
    } finally {
      deadline.cancel();
    }
  }

  Future<http.Response> _fetchWithRetry(
    Uri uri, {
    required Map<String, String> headers,
    required Duration timeout,
    required int maxAttempts,
  }) async {
    Object? lastError;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        CarinaLogger.info(
          'GET attempt $attempt/$maxAttempts '
          '(timeout: ${timeout.inSeconds}s) -> $uri',
          channel: 'HTTP',
        );
        return await _sendWithDeadline<http.Response>(
          'GET',
          uri,
          headers: headers,
          timeout: timeout,
          handle: http.Response.fromStream,
        );
      } on SocketException catch (e) {
        lastError = e;
      } on TimeoutException catch (e) {
        lastError = e;
      } on http.ClientException catch (e) {
        lastError = e;
      }

      if (attempt == maxAttempts) {
        CarinaLogger.warning(
          'GET failed after $attempt attempts: $uri',
          channel: 'HTTP',
          error: lastError,
        );
        if (lastError is http.ClientException) {
          throw lastError;
        }
        throw http.ClientException(
          'Request failed after $maxAttempts attempts',
          uri,
        );
      }

      final delayMs = 250 * attempt;
      CarinaLogger.warning(
        'Transient error on attempt $attempt/$maxAttempts. '
        'Retrying in ${delayMs}ms: $uri',
        channel: 'HTTP',
        error: lastError,
      );
      await Future<void>.delayed(Duration(milliseconds: delayMs));
    }

    // Unreachable: every iteration either returns or, on the last attempt,
    // throws above. Kept because Dart cannot see that the loop always exits.
    throw http.ClientException('Request failed', uri); // coverage:ignore-line
  }
}
