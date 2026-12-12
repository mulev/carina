/// The severity a record carried when it was logged.
///
/// Declared here rather than reused from `package:logger` so carina's public
/// surface never leaks a third-party enum; `CarinaLogger` maps between them.
enum CarinaLogLevel {
  /// Verbose tracing, kept local to the console.
  debug,

  /// Ordinary progress, kept local to the console.
  info,

  /// Something recoverable that a later crash report will want as context.
  warning,

  /// A failure worth reporting on its own.
  error,
}

/// Where `CarinaLogger` sends records that must outlive the console.
///
/// Carina never names a crash reporter, an analytics backend or a file. An app
/// — or carina's own observability facet — registers an implementation with
/// `CarinaLogger.sink`, and the logger hands it every warning and error it
/// handles, already redacted. What a warning is worth versus an error is the
/// sink's decision, not the logger's.
abstract interface class CarinaLogSink {
  /// Accepts one record.
  ///
  /// Must not throw, and must not return a future the caller is expected to
  /// await: logging is synchronous at every call site, and a sink whose
  /// channel is down must not turn a logged error into an unhandled async
  /// one. A sink that is disabled, or not yet connected, simply returns.
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  });
}

/// The default sink. Accepts nothing, so an app that registers no sink pays
/// one virtual call per warning or error.
class NoOpCarinaLogSink implements CarinaLogSink {
  /// Creates the no-op sink. Const, so registering it allocates nothing.
  const NoOpCarinaLogSink();

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {}
}
