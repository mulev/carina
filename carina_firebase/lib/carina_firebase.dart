/// Carina's Firebase-backed observability adapters, and the one call that
/// brings Firebase up behind the guarded bootstrap.
///
/// A separate package rather than part of carina, which is what makes
/// Firebase opt-in: a plugin in a package's pubspec is registered in every
/// app that depends on it, whatever that app imports, so an app that wants no
/// Firebase adds no `carina_firebase`.
///
/// ```dart
/// await registerFirebaseObservability(
///   options: DefaultFirebaseOptions.currentPlatform, // the app's own file
///   buildServices: () => ObservabilityServices(
///     crashReporter: FirebaseCrashReporter(),
///     performanceMonitor: FirebasePerformanceMonitor(),
///     analytics: FirebaseAnalyticsService(),
///     // remoteConfig is left out, so it stays a no-op
///   ),
/// );
/// ```
library;

export 'src/firebase_analytics_service.dart';
export 'src/firebase_crash_reporter.dart';
export 'src/firebase_observability.dart';
export 'src/firebase_performance_monitor.dart';
export 'src/firebase_remote_config_service.dart';
