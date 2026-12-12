/// The remote-value contract an app's config backend implements.
///
/// Every getter answers from the last activated snapshot, so a call is cheap
/// and never waits on the network.
abstract class RemoteConfigService {
  /// Brings the backend up and applies its fetch policy.
  Future<void> initialize();

  /// Fetches the newest values and activates them, reporting whether the
  /// activated set changed.
  Future<bool> fetchAndActivate();

  /// The string at [key], or the empty string when it is not set.
  String getString(String key);

  /// The flag at [key], or false when it is not set.
  bool getBool(String key);

  /// The integer at [key], or 0 when it is not set.
  int getInt(String key);

  /// The double at [key], or 0.0 when it is not set.
  double getDouble(String key);

  /// Registers [defaults] as the values to answer with until a fetch lands.
  Future<void> setDefaults(Map<String, Object?> defaults);

  /// Whether values come from a backend.
  bool get isEnabled;
}

/// The remote config an app gets until it registers one of its own: every
/// value is the type's zero, so a flag read before any backend exists is off.
class NoOpRemoteConfigService implements RemoteConfigService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> fetchAndActivate() async => false;

  @override
  String getString(String key) => '';

  @override
  bool getBool(String key) => false;

  @override
  int getInt(String key) => 0;

  @override
  double getDouble(String key) => 0.0;

  @override
  Future<void> setDefaults(Map<String, Object?> defaults) async {}

  @override
  bool get isEnabled => false;
}
