import 'observability.dart';

/// The services [bootstrapObservability] registers, built together once the
/// platform backend is up.
///
/// Every field is optional, mirroring [Observability.initialize]: a service
/// left out keeps its no-op default rather than being registered.
final class ObservabilityServices {
  /// Names the services to register; every slot left out stays a no-op.
  const ObservabilityServices({
    this.crashReporter,
    this.performanceMonitor,
    this.analytics,
    this.remoteConfig,
  });

  /// Registered as the crash reporter, or null to keep the no-op.
  final CrashReporter? crashReporter;

  /// Registered as the performance monitor, or null to keep the no-op.
  final PerformanceMonitor? performanceMonitor;

  /// Registered as the analytics service, or null to keep the no-op.
  final AnalyticsService? analytics;

  /// Registered as the remote config service, or null to keep the no-op.
  final RemoteConfigService? remoteConfig;
}

/// Brings the platform backend up and registers the observability services,
/// falling back to the no-op implementations if any part of that fails.
///
/// Observability is not worth a launch failure: a device with no Play Services,
/// a missing config file or an offline first run must still open the app.
/// Everything runs inside one guard and returns whether the services went live,
/// so the caller decides what to do about it rather than being thrown at.
///
/// [buildServices] is a callback rather than a value because the concrete
/// adapters read `FirebaseX.instance` in their constructors, which throws until
/// [initializeBackend] has completed. Constructing them any earlier is itself
/// one of the failures this function exists to absorb.
///
/// A failure part-way through rolls the registry back to the no-ops. The
/// services share one backend, so a partial registration means the backend is
/// unhealthy, and "crash reporting is live but performance is silently a no-op"
/// is a worse state to debug than "observability is off".
///
/// [onError] receives the failure. Without it the error is dropped — by then
/// the crash reporter is a no-op, so there is nowhere left to report it.
Future<bool> bootstrapObservability({
  required Future<void> Function() initializeBackend,
  required ObservabilityServices Function() buildServices,
  void Function(Object error, StackTrace stack)? onError,
}) async {
  try {
    await initializeBackend();
    final services = buildServices();
    await Observability.initialize(
      crashReporter: services.crashReporter,
      performanceMonitor: services.performanceMonitor,
      analytics: services.analytics,
      remoteConfig: services.remoteConfig,
    );
    return true;
  } on Object catch (error, stack) {
    Observability.reset();
    onError?.call(error, stack);
    return false;
  }
}
