/// Carina's observability: four service slots, one guarded bootstrap, and the
/// sink that turns a logged error into a crash report.
///
/// Nothing here reaches a backend. `Observability` holds one implementation per
/// concern — crash reporting, performance, analytics, remote config — each
/// defaulting to a no-op, so an app with no backend behaves like one whose
/// backend is unreachable. `bootstrapObservability` registers all four behind
/// one guard and rolls back to the no-ops if any part fails.
///
/// The Firebase-backed adapters live in `package:carina/observability_firebase.dart`,
/// a separate import so an app that never uses them never compiles them in.
library;

export 'src/observability/crash_reporter_log_sink.dart';
export 'src/observability/observability.dart';
export 'src/observability/observability_bootstrap.dart';
