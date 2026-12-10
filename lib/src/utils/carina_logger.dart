import 'package:flutter/foundation.dart';
// `web.dart` rather than `logger.dart`: the umbrella also exports the file
// outputs, whose stub imports `dart:io` on every platform, which keeps every
// library that reaches this one off the web and off WASM. Carina prints to the
// console and never writes a log file.
import 'package:logger/web.dart';

import 'log_redactor.dart';
import 'log_sink.dart';

/// Funnels every log call through redaction before printing it and offering it
/// to the registered [sink].
///
/// Carina ships no channel constants. A caller that wants its lines grouped
/// passes `channel:` and gets a `[Channel] ` prefix; everything else is the
/// message it wrote.
class CarinaLogger {
  static final _logger = Logger(
    printer: _CustomPrinter(),
    level: Level.debug,
    filter: ProductionFilter(),
  );

  /// When true, suppresses console output and sink forwarding alike.
  static bool _testMode = false;

  /// Where warnings and errors go beyond the console.
  ///
  /// Carina's observability facet registers one at bootstrap; an app may
  /// register its own instead. Assigning `const NoOpCarinaLogSink()` turns
  /// forwarding off.
  static CarinaLogSink sink = const NoOpCarinaLogSink();

  /// Overrides [kDebugMode] for testing log forwarding in simulated release
  /// mode.
  @visibleForTesting
  static bool? debugModeOverride;

  /// Suppresses logging output for the duration of a test.
  static void enableTestMode() => _testMode = true;

  /// Restores logging output after [enableTestMode].
  static void disableTestMode() => _testMode = false;

  /// Logs [message] at debug level, tagged with [channel] when one is given.
  static void debug(String message, {String? channel}) =>
      _log(Level.debug, _tagged(message, channel));

  /// Logs [message] at info level, tagged with [channel] when one is given.
  static void info(String message, {String? channel}) =>
      _log(Level.info, _tagged(message, channel));

  /// Logs [message] at warning level, with [error] as its reason.
  static void warning(String message, {String? channel, Object? error}) =>
      _log(Level.warning, _tagged(message, channel), error: error);

  /// Logs [message] at error level, with [error] and [stackTrace] as evidence.
  static void error(
    String message, {
    String? channel,
    Object? error,
    StackTrace? stackTrace,
  }) => _log(
    Level.error,
    _tagged(message, channel),
    error: error,
    stackTrace: stackTrace,
  );

  static String _tagged(String message, String? channel) =>
      channel == null ? message : '[$channel] $message';

  /// Single funnel for every log call. Secrets are stripped here, once, so no
  /// call site has to remember to sanitize a URL before logging it.
  static void _log(
    Level level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final safeMessage = redactSecrets(message);
    final safeError = _redacted(error);

    _forwardToSink(
      level,
      safeMessage,
      error: safeError,
      stackTrace: stackTrace,
    );

    // Skip local logging in test mode
    if (_testMode) return;

    final messageWithLocation = '${_callerLocation()} $safeMessage';

    // `_log` is private and every caller passes one of these four. The
    // default arm is unreachable: it exists only because `Level` carries
    // values carina never logs at and the switch has to be exhaustive.
    switch (level) {
      case Level.debug:
        _logger.d(messageWithLocation);
      case Level.info:
        _logger.i(messageWithLocation);
      case Level.warning:
        _logger.w(messageWithLocation, error: safeError);
      case Level.error:
        _logger.e(
          messageWithLocation,
          error: safeError,
          stackTrace: stackTrace,
        );
      default:
        _logger.d(messageWithLocation); // coverage:ignore-line
    }
  }

  /// Returns [error] as-is unless its text carries a secret, in which case the
  /// redacted text replaces it. Both destinations stringify the error — a sink
  /// sends `toString()`, and so does the local printer — so substituting a
  /// String changes nothing observable; the object is kept simply because
  /// there is no reason to replace it when it is already clean.
  static Object? _redacted(Object? error) {
    if (error == null) return null;
    final text = error.toString();
    final safe = redactSecrets(text);
    return safe == text ? error : safe;
  }

  static void _forwardToSink(
    Level level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if ((debugModeOverride ?? kDebugMode) || _testMode) return;

    // Only warnings and errors cross the seam; debug and info stay local.
    final CarinaLogLevel sinkLevel;
    if (level == Level.error) {
      sinkLevel = CarinaLogLevel.error;
    } else if (level == Level.warning) {
      sinkLevel = CarinaLogLevel.warning;
    } else {
      return;
    }

    // The error holds the reason. A breadcrumb that says only "something
    // failed" cannot be diagnosed from a crash report, so it is composed here
    // rather than left to each sink to inline by hand.
    final text = sinkLevel == CarinaLogLevel.warning
        ? (error == null ? '[WARNING] $message' : '[WARNING] $message — $error')
        : message;

    // A sink is third-party code on a synchronous path. One try/catch here
    // does the job the donor's `unawaited(...).catchError` did: logging must
    // never become a source of errors. There is nowhere left to report a
    // failure to, so it is dropped.
    try {
      sink.write(sinkLevel, text, error: error, stackTrace: stackTrace);
    } on Object catch (_) {}
  }

  /// Extracts the first stack frame outside this file as `[file.dart:line]`.
  static String _callerLocation() {
    final frames = StackTrace.current.toString().split('\n');
    for (var i = 1; i < frames.length && i < 8; i++) {
      final match = RegExp(
        r'([A-Za-z0-9_]+\.dart):(\d+):\d+',
      ).firstMatch(frames[i]);
      if (match == null) continue;
      if (match.group(1) == 'carina_logger.dart') continue;
      return '[${match.group(1)}:${match.group(2)}]';
    }
    return '[unknown]';
  }
}

/// Printer that gives clean output without the logger package's box drawing.
class _CustomPrinter extends LogPrinter {
  static final _levelEmojis = {
    Level.debug: '🐛',
    Level.info: '💡',
    Level.warning: '⚠️',
    Level.error: '❌',
  };

  @override
  List<String> log(LogEvent event) {
    final emoji = _levelEmojis[event.level] ?? '';
    final t = event.time;
    final ts =
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')}.'
        '${t.millisecond.toString().padLeft(3, '0')}';
    final lines = <String>['$emoji $ts ${event.message}'];

    if (event.error != null) {
      lines.add('  └─ Error: ${event.error}');
    }

    if (event.stackTrace != null) {
      lines
        ..add('  └─ Stack trace:')
        ..addAll(
          event.stackTrace
              .toString()
              .split('\n')
              .take(5)
              .map((line) => '    $line'),
        );
    }

    return lines;
  }
}
