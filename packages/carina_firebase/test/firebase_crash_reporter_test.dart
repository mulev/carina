import 'package:carina_firebase/carina_firebase.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'firebase_crash_reporter_test.mocks.dart';

@GenerateMocks([FirebaseCrashlytics])
void main() {
  late MockFirebaseCrashlytics mockCrashlytics;
  late FirebaseCrashReporter reporter;

  setUp(() {
    mockCrashlytics = MockFirebaseCrashlytics();
    reporter = FirebaseCrashReporter(crashlytics: mockCrashlytics);
  });

  group('FirebaseCrashReporter', () {
    test('log calls FirebaseCrashlytics.log', () {
      reporter.log('test breadcrumb');

      verify(mockCrashlytics.log('test breadcrumb')).called(1);
    });

    test('recordError calls FirebaseCrashlytics.recordError', () async {
      final error = Exception('boom');
      final stack = StackTrace.current;

      when(
        mockCrashlytics.recordError(
          any,
          any,
          fatal: anyNamed('fatal'),
          reason: anyNamed('reason'),
          information: anyNamed('information'),
          printDetails: anyNamed('printDetails'),
        ),
      ).thenAnswer((_) async {});

      await reporter.recordError(error, stack, fatal: true);

      verify(mockCrashlytics.recordError(error, stack, fatal: true)).called(1);
    });

    test(
      'recordFlutterError calls FirebaseCrashlytics.recordFlutterFatalError',
      () async {
        final details = FlutterErrorDetails(
          exception: Exception('flutter err'),
        );

        when(
          mockCrashlytics.recordFlutterFatalError(any),
        ).thenAnswer((_) async {});

        await reporter.recordFlutterError(details);

        verify(mockCrashlytics.recordFlutterFatalError(details)).called(1);
      },
    );

    test('setCustomKey calls FirebaseCrashlytics.setCustomKey', () async {
      when(mockCrashlytics.setCustomKey(any, any)).thenAnswer((_) async {});

      await reporter.setCustomKey('env', 'production');

      verify(mockCrashlytics.setCustomKey('env', 'production')).called(1);
    });

    test('setUserId calls FirebaseCrashlytics.setUserIdentifier', () async {
      when(mockCrashlytics.setUserIdentifier(any)).thenAnswer((_) async {});

      await reporter.setUserId('user-42');

      verify(mockCrashlytics.setUserIdentifier('user-42')).called(1);
    });

    test('isEnabled returns true', () {
      expect(reporter.isEnabled, isTrue);
    });

    test('initialize calls setCrashlyticsCollectionEnabled(true)', () async {
      when(
        mockCrashlytics.setCrashlyticsCollectionEnabled(any),
      ).thenAnswer((_) async {});

      await reporter.initialize();

      verify(mockCrashlytics.setCrashlyticsCollectionEnabled(true)).called(1);
    });
  });
}
