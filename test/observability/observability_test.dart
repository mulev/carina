import 'package:carina/observability.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mock implementations for testing the registry.
class _MockCrashReporter extends CrashReporter {
  bool initializeCalled = false;

  @override
  Future<void> initialize() async {
    initializeCalled = true;
  }

  @override
  void log(String message) {}
  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) async {}
  @override
  Future<void> recordFlutterError(FlutterErrorDetails details) async {}
  @override
  Future<void> setCustomKey(String key, Object value) async {}
  @override
  Future<void> setUserId(String? userId) async {}
  @override
  bool get isEnabled => true;
}

class _MockPerformanceMonitor extends PerformanceMonitor {
  bool initializeCalled = false;

  @override
  Future<void> initialize() async {
    initializeCalled = true;
  }

  @override
  PerformanceTrace startTrace(String name) => _MockTrace();
  @override
  bool get isEnabled => true;
}

class _MockTrace extends PerformanceTrace {
  @override
  void start() {}
  @override
  void stop() {}
  @override
  void putAttribute(String name, String value) {}
  @override
  void incrementMetric(String name, [int value = 1]) {}
}

class _MockAnalyticsService extends AnalyticsService {
  bool initializeCalled = false;

  @override
  Future<void> initialize() async {
    initializeCalled = true;
  }

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {}
  @override
  Future<void> setUserId(String? userId) async {}
  @override
  Future<void> setUserProperty(String name, String? value) async {}
  @override
  bool get isEnabled => true;
}

class _MockRemoteConfigService extends RemoteConfigService {
  bool initializeCalled = false;

  @override
  Future<void> initialize() async {
    initializeCalled = true;
  }

  @override
  Future<bool> fetchAndActivate() async => true;
  @override
  String getString(String key) => 'mock';
  @override
  bool getBool(String key) => true;
  @override
  int getInt(String key) => 42;
  @override
  double getDouble(String key) => 3.14;
  @override
  Future<void> setDefaults(Map<String, Object?> defaults) async {}
  @override
  bool get isEnabled => true;
}

void main() {
  tearDown(Observability.reset);

  group('Observability registry - defaults', () {
    test('returns NoOpCrashReporter when no crash reporter registered', () {
      expect(Observability.crashReporter, isA<NoOpCrashReporter>());
    });

    test(
      'returns NoOpPerformanceMonitor when no performance monitor registered',
      () {
        expect(Observability.performanceMonitor, isA<NoOpPerformanceMonitor>());
      },
    );

    test('returns NoOpAnalyticsService when no analytics registered', () {
      expect(Observability.analytics, isA<NoOpAnalyticsService>());
    });

    test(
      'returns NoOpRemoteConfigService when no remote config registered',
      () {
        expect(Observability.remoteConfig, isA<NoOpRemoteConfigService>());
      },
    );
  });

  group('Observability registry - initialize', () {
    test('initialize registers provided services', () async {
      final crashReporter = _MockCrashReporter();
      final perfMonitor = _MockPerformanceMonitor();
      final analytics = _MockAnalyticsService();
      final remoteConfig = _MockRemoteConfigService();

      await Observability.initialize(
        crashReporter: crashReporter,
        performanceMonitor: perfMonitor,
        analytics: analytics,
        remoteConfig: remoteConfig,
      );

      expect(Observability.crashReporter, same(crashReporter));
      expect(Observability.performanceMonitor, same(perfMonitor));
      expect(Observability.analytics, same(analytics));
      expect(Observability.remoteConfig, same(remoteConfig));
    });

    test('initialize calls initialize on each provided service', () async {
      final crashReporter = _MockCrashReporter();
      final perfMonitor = _MockPerformanceMonitor();
      final analytics = _MockAnalyticsService();
      final remoteConfig = _MockRemoteConfigService();

      await Observability.initialize(
        crashReporter: crashReporter,
        performanceMonitor: perfMonitor,
        analytics: analytics,
        remoteConfig: remoteConfig,
      );

      expect(crashReporter.initializeCalled, isTrue);
      expect(perfMonitor.initializeCalled, isTrue);
      expect(analytics.initializeCalled, isTrue);
      expect(remoteConfig.initializeCalled, isTrue);
    });
  });

  group('Observability registry - reset', () {
    test('reset restores no-op defaults', () async {
      await Observability.initialize(
        crashReporter: _MockCrashReporter(),
        performanceMonitor: _MockPerformanceMonitor(),
        analytics: _MockAnalyticsService(),
        remoteConfig: _MockRemoteConfigService(),
      );

      Observability.reset();

      expect(Observability.crashReporter, isA<NoOpCrashReporter>());
      expect(Observability.performanceMonitor, isA<NoOpPerformanceMonitor>());
      expect(Observability.analytics, isA<NoOpAnalyticsService>());
      expect(Observability.remoteConfig, isA<NoOpRemoteConfigService>());
    });
  });

  group('Observability registry - end-to-end', () {
    test(
      'works end-to-end with no-op defaults (no crashes, no side effects)',
      () async {
        // Initialize with no providers — everything stays no-op
        await Observability.initialize();

        // All methods should be callable without throwing
        expect(() => Observability.crashReporter.log('test'), returnsNormally);
        expect(
          () async => Observability.crashReporter.recordError(
            Exception('test'),
            StackTrace.current,
          ),
          returnsNormally,
        );
        expect(
          () => Observability.performanceMonitor.startTrace('test'),
          returnsNormally,
        );
        expect(
          () async => Observability.analytics.logEvent('test'),
          returnsNormally,
        );
        expect(Observability.remoteConfig.getString('key'), equals(''));
        expect(Observability.remoteConfig.getBool('key'), isFalse);
        expect(Observability.remoteConfig.getInt('key'), equals(0));
        expect(Observability.remoteConfig.getDouble('key'), equals(0.0));
      },
    );
  });
}
