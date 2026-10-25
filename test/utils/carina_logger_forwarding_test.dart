import 'dart:async';

import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

/// A sink that records what the logger handed it.
class _RecordingLogSink implements CarinaLogSink {
  final Map<CarinaLogLevel, int> callCounts = <CarinaLogLevel, int>{};
  String? lastMessage;
  Object? lastError;
  StackTrace? lastStackTrace;

  int countAt(CarinaLogLevel level) => callCounts[level] ?? 0;

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    callCounts.update(level, (count) => count + 1, ifAbsent: () => 1);
    lastMessage = message;
    lastError = error;
    lastStackTrace = stackTrace;
  }
}

/// A sink whose channel is down.
class _FailingLogSink implements CarinaLogSink {
  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => throw Exception('log channel died');
}

/// An exception that prints a URL, the way `http.ClientException` does.
///
/// Carina depends on no HTTP client, and a test must not add one, so the
/// donor's `ClientException` is replaced by the smallest object that carries
/// the same secret into `toString()`.
class _UrlCarryingException implements Exception {
  const _UrlCarryingException(this.message, this.uri);

  final String message;
  final Uri uri;

  @override
  String toString() => 'ClientException: $message, uri=$uri';
}

void main() {
  group('CarinaLogger - forwarding to the registered sink', () {
    late _RecordingLogSink sink;

    setUp(() {
      sink = _RecordingLogSink();
      CarinaLogger.sink = sink;
      // Simulate release mode: forwarding is off in debug and in test mode.
      CarinaLogger.debugModeOverride = false;
      CarinaLogger.disableTestMode();
    });

    tearDown(() {
      CarinaLogger.debugModeOverride = null;
      CarinaLogger.enableTestMode();
      CarinaLogger.sink = const NoOpCarinaLogSink();
    });

    test('error forwards at CarinaLogLevel.error in release mode', () {
      final error = Exception('boom');
      final stack = StackTrace.current;

      CarinaLogger.error('something broke', error: error, stackTrace: stack);

      expect(sink.countAt(CarinaLogLevel.error), 1);
      expect(sink.lastStackTrace, same(stack));
    });

    test('error forwards the message when no error object is given', () {
      CarinaLogger.error('something broke');

      expect(sink.countAt(CarinaLogLevel.error), 1);
      expect(sink.lastMessage, 'something broke');
      expect(sink.lastError, isNull);
      expect(
        sink.lastStackTrace,
        isNull,
        reason:
            'substituting StackTrace.current is the sink\'s job — the logger '
            'reports what the call site gave it',
      );
    });

    test('warning forwards at CarinaLogLevel.warning in release mode', () {
      CarinaLogger.warning('disk almost full');

      expect(sink.countAt(CarinaLogLevel.warning), 1);
      expect(sink.lastMessage, contains('disk almost full'));
    });

    test('warning forwarding carries the error text', () {
      CarinaLogger.warning(
        'cover extraction failed',
        error: 'covers is a file',
      );

      expect(sink.countAt(CarinaLogLevel.warning), 1);
      expect(sink.lastMessage, contains('cover extraction failed'));
      expect(
        sink.lastMessage,
        contains('covers is a file'),
        reason: 'a breadcrumb without the reason is not diagnosable remotely',
      );
    });

    test('a channel is prefixed onto the forwarded warning', () {
      CarinaLogger.warning('disk almost full', channel: 'Storage');

      expect(sink.lastMessage, '[WARNING] [Storage] disk almost full');
    });

    test('a channel is prefixed onto the forwarded error', () {
      CarinaLogger.error('write failed', channel: 'Storage');

      expect(sink.lastMessage, '[Storage] write failed');
    });

    test('a null channel adds no prefix', () {
      CarinaLogger.error('write failed', channel: null);

      expect(sink.lastMessage, 'write failed');
    });

    test('debug does not reach the sink', () {
      CarinaLogger.debug('verbose trace');

      expect(sink.callCounts, isEmpty);
    });

    test('info does not reach the sink', () {
      CarinaLogger.info('app started');

      expect(sink.callCounts, isEmpty);
    });

    test('no forwarding when the sink is the no-op', () {
      CarinaLogger.sink = const NoOpCarinaLogSink();

      CarinaLogger.error('error with no-op sink');

      expect(sink.callCounts, isEmpty);
    });

    test('no forwarding in test mode regardless of the sink', () {
      CarinaLogger.enableTestMode();

      CarinaLogger.error('error in test mode');
      CarinaLogger.warning('warning in test mode');

      expect(sink.callCounts, isEmpty);
    });

    test('redacts secrets in a forwarded warning message', () {
      CarinaLogger.warning(
        'HTTP GET failed: https://x.test/v1?q=a&key=AIzaSySecret',
      );

      expect(
        sink.lastMessage,
        '[WARNING] HTTP GET failed: https://x.test/v1?q=a&key=REDACTED',
      );
    });

    test('redacts secrets in a forwarded error message', () {
      CarinaLogger.error('boom: https://x.test/v1?access_token=AIzaSySecret');

      expect(sink.lastMessage, 'boom: https://x.test/v1?access_token=REDACTED');
    });

    test('redacts secrets carried by the error object', () {
      CarinaLogger.error(
        'catalog classification failed',
        error: _UrlCarryingException(
          'Connection reset',
          Uri.parse('https://x.test/v1?key=AIzaSySecret'),
        ),
      );

      expect(sink.lastError.toString(), isNot(contains('AIzaSySecret')));
      expect(sink.lastError.toString(), contains('key=REDACTED'));
    });

    test('leaves an error that carries no secret untouched', () {
      CarinaLogger.error('write failed', error: Exception('disk full'));

      expect(sink.lastError.toString(), 'Exception: disk full');
    });

    test('a sink that throws does not raise an error from logging', () async {
      // The donor forwarded fire-and-forget, so a rejected future would land
      // as an unhandled async error — raised from inside the logger, which is
      // where errors end rather than start. Carina's seam is synchronous, so
      // the same guarantee is a try/catch, and this is what proves it is there.
      CarinaLogger.sink = _FailingLogSink();

      Object? uncaught;
      await runZonedGuarded(() async {
        expect(
          () => CarinaLogger.error('something broke', error: Exception('boom')),
          returnsNormally,
        );
        await Future<void>.delayed(Duration.zero);
      }, (error, stack) => uncaught = error);

      expect(uncaught, isNull);
    });
  });
}
