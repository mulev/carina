import 'package:flutter/foundation.dart';

/// The crash-reporting contract an app's backend adapter implements.
///
/// Carina never names a backend. `observability_firebase.dart` ships a
/// Crashlytics-backed implementation; an app with another vendor writes its own
/// and hands it to `Observability.initialize`.
abstract class CrashReporter {
  /// Brings the backend up and turns collection on.
  ///
  /// Called by `Observability.initialize` once the service is registered, so an
  /// adapter never has to be initialised by hand.
  Future<void> initialize();

  /// Leaves [message] as a breadcrumb on the next report.
  ///
  /// Synchronous on purpose: breadcrumbs are written from log call sites, which
  /// do not await.
  void log(String message);

  /// Reports [error] with the [stackTrace] that produced it.
  ///
  /// [fatal] marks a failure the app did not survive; everything carina
  /// forwards is non-fatal.
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  });

  /// Reports a framework-level failure caught by `FlutterError.onError`.
  Future<void> recordFlutterError(FlutterErrorDetails details);

  /// Attaches [key] to every subsequent report, with [value] as its content.
  Future<void> setCustomKey(String key, Object value);

  /// Identifies who hit the next crash, or clears the identity when [userId]
  /// is null.
  Future<void> setUserId(String? userId);

  /// Whether reports reach a backend.
  ///
  /// False for the no-op, so a caller can skip composing a report nobody will
  /// read.
  bool get isEnabled;
}

/// The crash reporter an app gets until it registers one of its own: accepts
/// every call and keeps nothing.
class NoOpCrashReporter implements CrashReporter {
  @override
  Future<void> initialize() async {}

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) async {}

  @override
  Future<void> recordFlutterError(FlutterErrorDetails details) async {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  bool get isEnabled => false;
}
