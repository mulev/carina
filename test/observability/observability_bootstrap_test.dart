import 'package:carina/observability.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stand-ins for the real adapters, each extending its no-op counterpart so it
/// carries only what the tests inspect: `isEnabled` is what separates a
/// registered service from the default the registry falls back to.
class _FakeCrashReporter extends NoOpCrashReporter {
  bool initializeCalled = false;

  @override
  Future<void> initialize() async {
    initializeCalled = true;
  }

  @override
  bool get isEnabled => true;
}

class _FakePerformanceMonitor extends NoOpPerformanceMonitor {
  @override
  bool get isEnabled => true;
}

class _FakeAnalyticsService extends NoOpAnalyticsService {
  @override
  bool get isEnabled => true;
}

class _FakeRemoteConfigService extends NoOpRemoteConfigService {
  @override
  bool get isEnabled => true;
}

/// Registers fine, then fails while initializing: the partial-registration
/// case, where earlier services are already live.
class _FailingPerformanceMonitor extends _FakePerformanceMonitor {
  @override
  Future<void> initialize() async =>
      throw StateError('performance unavailable');
}

ObservabilityServices _services({
  CrashReporter? crashReporter,
  PerformanceMonitor? performanceMonitor,
  AnalyticsService? analytics,
  RemoteConfigService? remoteConfig,
}) => ObservabilityServices(
  crashReporter: crashReporter ?? _FakeCrashReporter(),
  performanceMonitor: performanceMonitor ?? _FakePerformanceMonitor(),
  analytics: analytics ?? _FakeAnalyticsService(),
  remoteConfig: remoteConfig ?? _FakeRemoteConfigService(),
);

void _expectAllNoOp() {
  expect(Observability.crashReporter.isEnabled, isFalse);
  expect(Observability.performanceMonitor.isEnabled, isFalse);
  expect(Observability.analytics.isEnabled, isFalse);
  expect(Observability.remoteConfig.isEnabled, isFalse);
}

void main() {
  tearDown(Observability.reset);

  group('ObservabilityServices', () {
    test('leaves the slots a caller omits null', () {
      final services = ObservabilityServices(
        crashReporter: _FakeCrashReporter(),
      );

      expect(services.crashReporter, isNotNull);
      expect(services.performanceMonitor, isNull);
      expect(services.analytics, isNull);
      expect(services.remoteConfig, isNull);
    });

    test('is const-constructible with no services at all', () {
      const services = ObservabilityServices();

      expect(services.crashReporter, isNull);
    });
  });

  group('bootstrapObservability - backend available', () {
    test('registers every service and reports success', () async {
      final ok = await bootstrapObservability(
        initializeBackend: () async {},
        buildServices: _services,
      );

      expect(ok, isTrue);
      expect(Observability.crashReporter.isEnabled, isTrue);
      expect(Observability.performanceMonitor.isEnabled, isTrue);
      expect(Observability.analytics.isEnabled, isTrue);
      expect(Observability.remoteConfig.isEnabled, isTrue);
    });

    test('leaves an omitted service on its no-op default', () async {
      // Startup registers whichever adapters the build actually carries; the
      // rest stay off rather than being faked into place.
      final ok = await bootstrapObservability(
        initializeBackend: () async {},
        buildServices: () =>
            ObservabilityServices(crashReporter: _FakeCrashReporter()),
      );

      expect(ok, isTrue);
      expect(Observability.crashReporter.isEnabled, isTrue);
      expect(Observability.performanceMonitor.isEnabled, isFalse);
      expect(Observability.analytics.isEnabled, isFalse);
      expect(Observability.remoteConfig.isEnabled, isFalse);
    });

    test('initializes each registered service', () async {
      final reporter = _FakeCrashReporter();

      await bootstrapObservability(
        initializeBackend: () async {},
        buildServices: () => _services(crashReporter: reporter),
      );

      expect(reporter.initializeCalled, isTrue);
    });

    test('builds services only after the backend is up', () async {
      // The concrete adapters read `FirebaseX.instance` in their constructors,
      // which throws until `Firebase.initializeApp` has completed. Building
      // before that point is the bug this ordering prevents.
      var backendUp = false;
      var builtBeforeBackend = false;

      await bootstrapObservability(
        initializeBackend: () async {
          backendUp = true;
        },
        buildServices: () {
          if (!backendUp) builtBeforeBackend = true;
          return _services();
        },
      );

      expect(builtBeforeBackend, isFalse);
    });
  });

  group('bootstrapObservability - backend unavailable', () {
    test('leaves the no-ops in place when the backend throws', () async {
      final ok = await bootstrapObservability(
        initializeBackend: () async => throw StateError('no Firebase'),
        buildServices: _services,
      );

      expect(ok, isFalse);
      _expectAllNoOp();
    });

    test('leaves the no-ops in place when a constructor throws', () async {
      final ok = await bootstrapObservability(
        initializeBackend: () async {},
        buildServices: () => throw StateError('no default app'),
      );

      expect(ok, isFalse);
      _expectAllNoOp();
    });

    test('rolls back the services registered before the failing one', () async {
      // The crash reporter registers first and would otherwise stay live while
      // the performance monitor is a no-op, leaving startup half-observed.
      final ok = await bootstrapObservability(
        initializeBackend: () async {},
        buildServices: () =>
            _services(performanceMonitor: _FailingPerformanceMonitor()),
      );

      expect(ok, isFalse);
      _expectAllNoOp();
    });

    test('reports the failure instead of swallowing it', () async {
      Object? reported;
      StackTrace? reportedStack;

      await bootstrapObservability(
        initializeBackend: () async => throw StateError('no Firebase'),
        buildServices: _services,
        onError: (error, stack) {
          reported = error;
          reportedStack = stack;
        },
      );

      expect(reported, isA<StateError>());
      expect(reportedStack, isNotNull);
    });

    test('does not require an error handler', () async {
      await expectLater(
        bootstrapObservability(
          initializeBackend: () async => throw StateError('no Firebase'),
          buildServices: _services,
        ),
        completion(isFalse),
      );
    });
  });
}
