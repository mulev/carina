import 'package:carina/observability.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

/// A crash reporter that keeps what reached it, so the test can tell "the
/// chain is wired" from "the chain is silent".
class _RecordingCrashReporter extends NoOpCrashReporter {
  final List<Object> recorded = <Object>[];

  @override
  bool get isEnabled => true;

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) async => recorded.add(error);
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

void main() {
  late _RecordingCrashReporter reporter;

  ObservabilityServices buildServices() => ObservabilityServices(
    crashReporter: reporter,
    performanceMonitor: _FakePerformanceMonitor(),
    analytics: _FakeAnalyticsService(),
    remoteConfig: _FakeRemoteConfigService(),
  );

  setUp(() {
    reporter = _RecordingCrashReporter();
    // Startup wiring, exactly as an app's main() writes it.
    CarinaLogger.sink = const CrashReporterLogSink();
    // Simulate release mode: the logger forwards in neither debug nor test
    // mode, and without this the seam under test is never reached.
    CarinaLogger.debugModeOverride = false;
    CarinaLogger.disableTestMode();
  });

  tearDown(() {
    CarinaLogger.sink = const NoOpCarinaLogSink();
    CarinaLogger.debugModeOverride = null;
    CarinaLogger.enableTestMode();
    Observability.reset();
  });

  test(
    'a healthy backend registers four services and carries a log through',
    () async {
      final ok = await bootstrapObservability(
        initializeBackend: () async {},
        buildServices: buildServices,
      );

      expect(ok, isTrue);
      expect(Observability.crashReporter.isEnabled, isTrue);
      expect(Observability.performanceMonitor.isEnabled, isTrue);
      expect(Observability.analytics.isEnabled, isTrue);
      expect(Observability.remoteConfig.isEnabled, isTrue);

      CarinaLogger.error('boom');
      await pumpEventQueue();

      // app → utils → sink → registry → reporter, with nothing stubbed between.
      expect(reporter.recorded, <Object>['boom']);
    },
  );

  test(
    'a backend that is down leaves four no-ops and a silent logger',
    () async {
      final ok = await bootstrapObservability(
        initializeBackend: () async => throw StateError('no backend'),
        buildServices: buildServices,
      );

      expect(ok, isFalse);
      expect(Observability.crashReporter.isEnabled, isFalse);
      expect(Observability.performanceMonitor.isEnabled, isFalse);
      expect(Observability.analytics.isEnabled, isFalse);
      expect(Observability.remoteConfig.isEnabled, isFalse);

      CarinaLogger.error('boom');
      await pumpEventQueue();

      // Observability is not worth a launch failure: the log goes nowhere and
      // the app carries on.
      expect(reporter.recorded, isEmpty);
    },
  );
}
