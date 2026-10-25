import 'package:carina/observability.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NoOpAnalyticsService analytics;

  setUp(() {
    analytics = NoOpAnalyticsService();
  });

  group('NoOpAnalyticsService', () {
    test('initialize does nothing and does not throw', () async {
      await expectLater(analytics.initialize(), completes);
    });

    test('logEvent does nothing and does not throw', () async {
      await expectLater(analytics.logEvent('test_event'), completes);
      await expectLater(
        analytics.logEvent('test_event', parameters: {'key': 'value'}),
        completes,
      );
    });

    test('setUserId does nothing and does not throw', () async {
      await expectLater(analytics.setUserId('user123'), completes);
      await expectLater(analytics.setUserId(null), completes);
    });

    test('setUserProperty does nothing and does not throw', () async {
      await expectLater(analytics.setUserProperty('locale', 'en'), completes);
      await expectLater(analytics.setUserProperty('locale', null), completes);
    });

    test('isEnabled returns false', () {
      expect(analytics.isEnabled, isFalse);
    });
  });
}
