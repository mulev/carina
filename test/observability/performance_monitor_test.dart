import 'package:carina/observability.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NoOpPerformanceMonitor monitor;

  setUp(() {
    monitor = NoOpPerformanceMonitor();
  });

  group('NoOpPerformanceMonitor', () {
    test('initialize does nothing and does not throw', () async {
      await expectLater(monitor.initialize(), completes);
    });

    test('startTrace returns a no-op trace that can start and stop', () {
      final trace = monitor.startTrace('test_trace');
      expect(trace, isNotNull);
      expect(trace.start, returnsNormally);
      expect(trace.stop, returnsNormally);
      expect(() => trace.putAttribute('name', 'value'), returnsNormally);
      expect(() => trace.incrementMetric('metric'), returnsNormally);
      expect(() => trace.incrementMetric('metric', 5), returnsNormally);
    });

    test('isEnabled returns false', () {
      expect(monitor.isEnabled, isFalse);
    });
  });
}
