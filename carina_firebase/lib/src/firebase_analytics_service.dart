import 'package:carina/observability.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

/// Adapts [FirebaseAnalytics] to the [AnalyticsService] contract.
class FirebaseAnalyticsService implements AnalyticsService {
  /// Logs through [analytics], defaulting to the Analytics singleton.
  ///
  /// The singleton throws until `Firebase.initializeApp` has completed, which
  /// is why `bootstrapObservability` builds adapters behind a callback.
  FirebaseAnalyticsService({FirebaseAnalytics? analytics})
    : _analytics =
          analytics ?? FirebaseAnalytics.instance; // coverage:ignore-line

  final FirebaseAnalytics _analytics;

  @override
  Future<void> initialize() => _analytics.setAnalyticsCollectionEnabled(true);

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) =>
      _analytics.logEvent(name: name, parameters: parameters);

  @override
  Future<void> setUserId(String? userId) => _analytics.setUserId(id: userId);

  @override
  Future<void> setUserProperty(String name, String? value) =>
      _analytics.setUserProperty(name: name, value: value);

  @override
  bool get isEnabled => true;
}
