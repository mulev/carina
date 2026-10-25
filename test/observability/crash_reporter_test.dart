import 'package:carina/observability.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NoOpCrashReporter reporter;

  setUp(() {
    reporter = NoOpCrashReporter();
  });

  group('NoOpCrashReporter', () {
    test('initialize does nothing and does not throw', () async {
      await expectLater(reporter.initialize(), completes);
    });

    test('log does nothing and does not throw', () {
      expect(() => reporter.log('test message'), returnsNormally);
    });

    test('recordError does nothing and does not throw', () async {
      await expectLater(
        reporter.recordError(Exception('test'), StackTrace.current),
        completes,
      );
    });

    test('recordFlutterError does nothing and does not throw', () async {
      final details = FlutterErrorDetails(exception: Exception('test'));
      await expectLater(reporter.recordFlutterError(details), completes);
    });

    test('setCustomKey does nothing and does not throw', () async {
      await expectLater(reporter.setCustomKey('key', 'value'), completes);
    });

    test('setUserId does nothing and does not throw', () async {
      await expectLater(reporter.setUserId('user-42'), completes);
      await expectLater(reporter.setUserId(null), completes);
    });

    test('isEnabled returns false', () {
      expect(reporter.isEnabled, isFalse);
    });
  });
}
