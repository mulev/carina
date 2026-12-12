import 'package:carina/observability.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Adapts [FirebaseCrashlytics] to the [CrashReporter] contract.
class FirebaseCrashReporter implements CrashReporter {
  /// Reports through [crashlytics], defaulting to the Crashlytics singleton.
  ///
  /// The singleton throws until `Firebase.initializeApp` has completed, which
  /// is why `bootstrapObservability` builds adapters behind a callback.
  FirebaseCrashReporter({FirebaseCrashlytics? crashlytics})
    : _crashlytics =
          crashlytics ?? FirebaseCrashlytics.instance; // coverage:ignore-line

  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> initialize() =>
      _crashlytics.setCrashlyticsCollectionEnabled(true);

  @override
  void log(String message) => _crashlytics.log(message);

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) => _crashlytics.recordError(error, stackTrace, fatal: fatal);

  @override
  Future<void> recordFlutterError(FlutterErrorDetails details) =>
      _crashlytics.recordFlutterFatalError(details);

  @override
  Future<void> setCustomKey(String key, Object value) =>
      _crashlytics.setCustomKey(key, value);

  @override
  Future<void> setUserId(String? userId) async {
    if (userId != null) {
      await _crashlytics.setUserIdentifier(userId);
    }
  }

  @override
  bool get isEnabled => true;
}
