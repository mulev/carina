import 'package:carina/observability.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';

/// Adapts [FirebaseRemoteConfig] to the [RemoteConfigService] contract.
class FirebaseRemoteConfigService implements RemoteConfigService {
  /// Reads through [remoteConfig], defaulting to the Remote Config singleton.
  ///
  /// The singleton throws until `Firebase.initializeApp` has completed, which
  /// is why `bootstrapObservability` builds adapters behind a callback.
  FirebaseRemoteConfigService({FirebaseRemoteConfig? remoteConfig})
    : _remoteConfig =
          remoteConfig ?? FirebaseRemoteConfig.instance; // coverage:ignore-line

  final FirebaseRemoteConfig _remoteConfig;

  @override
  Future<void> initialize() => _remoteConfig.setConfigSettings(
    RemoteConfigSettings(
      fetchTimeout: const Duration(minutes: 1),
      minimumFetchInterval: const Duration(hours: 1),
    ),
  );

  @override
  Future<bool> fetchAndActivate() => _remoteConfig.fetchAndActivate();

  @override
  String getString(String key) => _remoteConfig.getString(key);

  @override
  bool getBool(String key) => _remoteConfig.getBool(key);

  @override
  int getInt(String key) => _remoteConfig.getInt(key);

  @override
  double getDouble(String key) => _remoteConfig.getDouble(key);

  @override
  Future<void> setDefaults(Map<String, Object?> defaults) =>
      _remoteConfig.setDefaults(defaults);

  @override
  bool get isEnabled => true;
}
