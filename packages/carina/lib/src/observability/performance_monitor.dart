/// The performance-tracing contract an app's backend adapter implements.
abstract class PerformanceMonitor {
  /// Brings the backend up and turns trace collection on.
  Future<void> initialize();

  /// Opens a trace called [name]. The caller starts and stops it.
  PerformanceTrace startTrace(String name);

  /// Whether traces reach a backend.
  bool get isEnabled;
}

/// One span of work, from [start] to [stop].
abstract class PerformanceTrace {
  /// Begins timing.
  void start();

  /// Ends timing and hands the span to the backend.
  void stop();

  /// Tags the span with [name] set to [value], for grouping in the console.
  void putAttribute(String name, String value);

  /// Adds [value] to the counter called [name].
  void incrementMetric(String name, [int value = 1]);
}

/// The performance monitor an app gets until it registers one of its own.
class NoOpPerformanceMonitor implements PerformanceMonitor {
  @override
  Future<void> initialize() async {}

  @override
  PerformanceTrace startTrace(String name) => _NoOpTrace();

  @override
  bool get isEnabled => false;
}

class _NoOpTrace implements PerformanceTrace {
  @override
  void start() {}

  @override
  void stop() {}

  @override
  void putAttribute(String name, String value) {}

  @override
  void incrementMetric(String name, [int value = 1]) {}
}
