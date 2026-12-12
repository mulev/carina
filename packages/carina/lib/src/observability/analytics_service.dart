/// The event-logging contract an app's analytics backend implements.
abstract class AnalyticsService {
  /// Brings the backend up and turns collection on.
  Future<void> initialize();

  /// Logs the event called [name], with [parameters] as its payload.
  Future<void> logEvent(String name, {Map<String, Object>? parameters});

  /// Attributes subsequent events to [userId], or to nobody when it is null.
  Future<void> setUserId(String? userId);

  /// Sets the user property [name] to [value], or clears it when [value] is
  /// null.
  Future<void> setUserProperty(String name, String? value);

  /// Whether events reach a backend.
  bool get isEnabled;
}

/// The analytics service an app gets until it registers one of its own.
class NoOpAnalyticsService implements AnalyticsService {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {}

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  Future<void> setUserProperty(String name, String? value) async {}

  @override
  bool get isEnabled => false;
}
