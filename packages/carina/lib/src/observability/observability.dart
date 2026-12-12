export 'analytics_service.dart';
export 'crash_reporter.dart';
export 'performance_monitor.dart';
export 'remote_config_service.dart';

import 'analytics_service.dart';
import 'crash_reporter.dart';
import 'performance_monitor.dart';
import 'remote_config_service.dart';

/// Central registry for observability services.
///
/// Call [initialize] once at app startup — or let `bootstrapObservability` do
/// it. Every slot defaults to a no-op, so an app with no backend behaves
/// identically to one whose backend is merely unreachable, and a caller never
/// has to null-check the service it reaches for.
class Observability {
  static CrashReporter _crashReporter = NoOpCrashReporter();
  static PerformanceMonitor _performanceMonitor = NoOpPerformanceMonitor();
  static AnalyticsService _analytics = NoOpAnalyticsService();
  static RemoteConfigService _remoteConfig = NoOpRemoteConfigService();

  /// The live crash reporter, or the no-op when none is registered.
  static CrashReporter get crashReporter => _crashReporter;

  /// The live performance monitor, or the no-op when none is registered.
  static PerformanceMonitor get performanceMonitor => _performanceMonitor;

  /// The live analytics service, or the no-op when none is registered.
  static AnalyticsService get analytics => _analytics;

  /// The live remote config, or the no-op when none is registered.
  static RemoteConfigService get remoteConfig => _remoteConfig;

  /// Registers each service that is given and initialises it.
  ///
  /// A slot left out keeps its no-op default rather than being cleared, so an
  /// app that ships two adapters is not forced to invent the other two.
  static Future<void> initialize({
    CrashReporter? crashReporter,
    PerformanceMonitor? performanceMonitor,
    AnalyticsService? analytics,
    RemoteConfigService? remoteConfig,
  }) async {
    if (crashReporter != null) {
      _crashReporter = crashReporter;
      await _crashReporter.initialize();
    }
    if (performanceMonitor != null) {
      _performanceMonitor = performanceMonitor;
      await _performanceMonitor.initialize();
    }
    if (analytics != null) {
      _analytics = analytics;
      await _analytics.initialize();
    }
    if (remoteConfig != null) {
      _remoteConfig = remoteConfig;
      await _remoteConfig.initialize();
    }
  }

  /// Resets every slot to its no-op default.
  ///
  /// `bootstrapObservability` calls this to roll a half-finished registration
  /// back; tests call it in `tearDown`, which is what keeps static state from
  /// leaking between them.
  static void reset() {
    _crashReporter = NoOpCrashReporter();
    _performanceMonitor = NoOpPerformanceMonitor();
    _analytics = NoOpAnalyticsService();
    _remoteConfig = NoOpRemoteConfigService();
  }
}
