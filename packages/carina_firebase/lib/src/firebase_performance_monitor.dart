import 'package:carina/observability.dart';
import 'package:firebase_performance/firebase_performance.dart';

/// Adapts [FirebasePerformance] to the [PerformanceMonitor] contract.
class FirebasePerformanceMonitor implements PerformanceMonitor {
  /// Traces through [performance], defaulting to the Performance singleton.
  ///
  /// The singleton throws until `Firebase.initializeApp` has completed, which
  /// is why `bootstrapObservability` builds adapters behind a callback.
  FirebasePerformanceMonitor({FirebasePerformance? performance})
    : _performance =
          performance ?? FirebasePerformance.instance; // coverage:ignore-line

  final FirebasePerformance _performance;

  @override
  Future<void> initialize() =>
      _performance.setPerformanceCollectionEnabled(true);

  @override
  PerformanceTrace startTrace(String name) =>
      FirebasePerformanceTrace(_performance.newTrace(name));

  @override
  bool get isEnabled => true;
}

/// Adapts one Firebase [Trace] to the [PerformanceTrace] contract.
class FirebasePerformanceTrace implements PerformanceTrace {
  /// Wraps [_trace], the handle `newTrace` returned.
  FirebasePerformanceTrace(this._trace);

  final Trace _trace;

  @override
  void start() => _trace.start();

  @override
  void stop() => _trace.stop();

  @override
  void putAttribute(String name, String value) =>
      _trace.putAttribute(name, value);

  @override
  void incrementMetric(String name, [int value = 1]) =>
      _trace.incrementMetric(name, value);
}
