/// Carina's Firebase-backed observability adapters, and the one call that
/// brings Firebase up behind the guarded bootstrap.
///
/// A second published entrypoint rather than part of
/// `package:carina/observability.dart`, which is what makes Firebase opt-in:
/// nothing reachable from that import names a `firebase_*` package, so an app
/// that never imports this library tree-shakes every adapter here.
///
/// ```dart
/// await registerFirebaseObservability(
///   options: DefaultFirebaseOptions.currentPlatform, // the app's own file
///   buildServices: () => (
///     crashReporter: FirebaseCrashReporter(),
///     performanceMonitor: FirebasePerformanceMonitor(),
///     analytics: FirebaseAnalyticsService(),
///     remoteConfig: null, // a slot left out stays a no-op
///   ),
/// );
/// ```
library;

export 'src/observability/firebase/firebase_analytics_service.dart';
export 'src/observability/firebase/firebase_crash_reporter.dart';
export 'src/observability/firebase/firebase_observability.dart';
export 'src/observability/firebase/firebase_performance_monitor.dart';
export 'src/observability/firebase/firebase_remote_config_service.dart';
