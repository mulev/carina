import 'package:carina_firebase/carina_firebase.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'firebase_performance_monitor_test.mocks.dart';

@GenerateMocks([FirebasePerformance, Trace])
void main() {
  late MockFirebasePerformance mockPerformance;
  late FirebasePerformanceMonitor monitor;

  setUp(() {
    mockPerformance = MockFirebasePerformance();
    monitor = FirebasePerformanceMonitor(performance: mockPerformance);
  });

  group('FirebasePerformanceMonitor', () {
    test('isEnabled returns true', () {
      expect(monitor.isEnabled, isTrue);
    });

    test('initialize enables performance collection', () async {
      when(
        mockPerformance.setPerformanceCollectionEnabled(any),
      ).thenAnswer((_) async {});

      await monitor.initialize();

      verify(mockPerformance.setPerformanceCollectionEnabled(true)).called(1);
    });

    test(
      'startTrace creates a FirebasePerformanceTrace wrapping a real Trace',
      () {
        final mockTrace = MockTrace();
        when(mockPerformance.newTrace(any)).thenReturn(mockTrace);

        final trace = monitor.startTrace('test_trace');

        verify(mockPerformance.newTrace('test_trace')).called(1);
        expect(trace, isA<FirebasePerformanceTrace>());
      },
    );
  });

  group('FirebasePerformanceTrace', () {
    late MockTrace mockTrace;
    late FirebasePerformanceTrace trace;

    setUp(() {
      mockTrace = MockTrace();
      trace = FirebasePerformanceTrace(mockTrace);
    });

    test('start calls underlying Trace.start', () {
      when(mockTrace.start()).thenAnswer((_) async {});

      trace.start();

      verify(mockTrace.start()).called(1);
    });

    test('stop calls underlying Trace.stop', () {
      when(mockTrace.stop()).thenAnswer((_) async {});

      trace.stop();

      verify(mockTrace.stop()).called(1);
    });

    test('putAttribute delegates correctly', () {
      trace.putAttribute('key', 'value');

      verify(mockTrace.putAttribute('key', 'value')).called(1);
    });

    test('incrementMetric delegates correctly', () {
      trace.incrementMetric('counter', 5);

      verify(mockTrace.incrementMetric('counter', 5)).called(1);
    });
  });
}
