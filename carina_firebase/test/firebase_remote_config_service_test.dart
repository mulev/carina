import 'package:carina_firebase/carina_firebase.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'firebase_remote_config_service_test.mocks.dart';

@GenerateMocks([FirebaseRemoteConfig])
void main() {
  late MockFirebaseRemoteConfig mockRemoteConfig;
  late FirebaseRemoteConfigService service;

  setUp(() {
    mockRemoteConfig = MockFirebaseRemoteConfig();
    service = FirebaseRemoteConfigService(remoteConfig: mockRemoteConfig);
  });

  group('FirebaseRemoteConfigService', () {
    test('initialize sets config settings with fetch interval', () async {
      when(mockRemoteConfig.setConfigSettings(any)).thenAnswer((_) async {});

      await service.initialize();

      final captured =
          verify(mockRemoteConfig.setConfigSettings(captureAny)).captured.single
              as RemoteConfigSettings;
      expect(captured.fetchTimeout, const Duration(minutes: 1));
      expect(captured.minimumFetchInterval, const Duration(hours: 1));
    });

    test('fetchAndActivate delegates and returns result', () async {
      when(mockRemoteConfig.fetchAndActivate()).thenAnswer((_) async => true);

      final result = await service.fetchAndActivate();

      expect(result, isTrue);
      verify(mockRemoteConfig.fetchAndActivate()).called(1);
    });

    test('getString delegates to FirebaseRemoteConfig.getString', () {
      when(mockRemoteConfig.getString(any)).thenReturn('value');

      final result = service.getString('key');

      expect(result, 'value');
      verify(mockRemoteConfig.getString('key')).called(1);
    });

    test('getBool delegates correctly', () {
      when(mockRemoteConfig.getBool(any)).thenReturn(true);

      final result = service.getBool('feature_flag');

      expect(result, isTrue);
      verify(mockRemoteConfig.getBool('feature_flag')).called(1);
    });

    test('getInt delegates correctly', () {
      when(mockRemoteConfig.getInt(any)).thenReturn(42);

      final result = service.getInt('max_retries');

      expect(result, 42);
      verify(mockRemoteConfig.getInt('max_retries')).called(1);
    });

    test('getDouble delegates correctly', () {
      when(mockRemoteConfig.getDouble(any)).thenReturn(3.14);

      final result = service.getDouble('ratio');

      expect(result, 3.14);
      verify(mockRemoteConfig.getDouble('ratio')).called(1);
    });

    test('setDefaults delegates correctly', () async {
      when(mockRemoteConfig.setDefaults(any)).thenAnswer((_) async {});

      await service.setDefaults({'timeout': 30, 'enabled': true});

      verify(
        mockRemoteConfig.setDefaults({'timeout': 30, 'enabled': true}),
      ).called(1);
    });

    test('isEnabled returns true', () {
      expect(service.isEnabled, isTrue);
    });
  });
}
