import 'package:carina_firebase/carina_firebase.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'firebase_analytics_service_test.mocks.dart';

@GenerateMocks([FirebaseAnalytics])
void main() {
  late MockFirebaseAnalytics mockAnalytics;
  late FirebaseAnalyticsService service;

  setUp(() {
    mockAnalytics = MockFirebaseAnalytics();
    service = FirebaseAnalyticsService(analytics: mockAnalytics);
  });

  group('FirebaseAnalyticsService', () {
    test('initialize enables analytics collection', () async {
      when(
        mockAnalytics.setAnalyticsCollectionEnabled(any),
      ).thenAnswer((_) async {});

      await service.initialize();

      verify(mockAnalytics.setAnalyticsCollectionEnabled(true)).called(1);
    });

    test(
      'logEvent calls FirebaseAnalytics.logEvent with name and params',
      () async {
        when(
          mockAnalytics.logEvent(
            name: anyNamed('name'),
            parameters: anyNamed('parameters'),
            callOptions: anyNamed('callOptions'),
          ),
        ).thenAnswer((_) async {});

        await service.logEvent('screen_view', parameters: {'screen': 'home'});

        verify(
          mockAnalytics.logEvent(
            name: 'screen_view',
            parameters: {'screen': 'home'},
          ),
        ).called(1);
      },
    );

    test('setUserId calls FirebaseAnalytics.setUserId', () async {
      when(
        mockAnalytics.setUserId(
          id: anyNamed('id'),
          callOptions: anyNamed('callOptions'),
        ),
      ).thenAnswer((_) async {});

      await service.setUserId('user-42');

      verify(mockAnalytics.setUserId(id: 'user-42')).called(1);
    });

    test('setUserProperty calls FirebaseAnalytics.setUserProperty', () async {
      when(
        mockAnalytics.setUserProperty(
          name: anyNamed('name'),
          value: anyNamed('value'),
          callOptions: anyNamed('callOptions'),
        ),
      ).thenAnswer((_) async {});

      await service.setUserProperty('theme', 'dark');

      verify(
        mockAnalytics.setUserProperty(name: 'theme', value: 'dark'),
      ).called(1);
    });

    test('isEnabled returns true', () {
      expect(service.isEnabled, isTrue);
    });
  });
}
