import 'dart:async';

import '../utils/log_sink.dart';
import 'observability.dart';

/// Sends what the app logs to whatever crash reporter is registered.
///
/// Install it once, at startup: `CarinaLogger.sink = const
/// CrashReporterLogSink();`. It reads the registry per call rather than
/// capturing a reporter, so install order does not matter and a rollback is
/// honoured: before `bootstrapObservability` runs — and again after a failure
/// resets the registry — `isEnabled` is false and every record is dropped.
final class CrashReporterLogSink implements CarinaLogSink {
  /// Creates the sink. Const, so installing it allocates nothing.
  const CrashReporterLogSink();

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final reporter = Observability.crashReporter;
    if (!reporter.isEnabled) return;

    switch (level) {
      case CarinaLogLevel.error:
        // Fire-and-forget: logging is synchronous at every call site. A
        // reporter whose channel is down must not turn a logged error into an
        // unhandled async one — errors end here, they do not start here.
        unawaited(
          reporter
              .recordError(
                error ?? message,
                stackTrace ?? StackTrace.current,
                fatal: false,
              )
              .catchError((Object _) {}),
        );
      case CarinaLogLevel.warning:
        // CarinaLogger has already folded the error into the text, so a
        // breadcrumb composed again here would carry the reason twice.
        reporter.log(message);
      case CarinaLogLevel.debug || CarinaLogLevel.info:
        return;
    }
  }
}
