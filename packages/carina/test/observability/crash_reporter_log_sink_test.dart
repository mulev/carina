import 'package:carina/observability.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

/// One `recordError` call, as the reporter saw it.
typedef _RecordedError = ({Object error, StackTrace stackTrace, bool fatal});

/// A crash reporter that keeps what the sink handed it.
class _RecordingCrashReporter extends NoOpCrashReporter {
  _RecordingCrashReporter({this.enabled = true});

  final bool enabled;
  final List<String> logged = <String>[];
  final List<_RecordedError> recorded = <_RecordedError>[];

  @override
  bool get isEnabled => enabled;

  @override
  void log(String message) => logged.add(message);

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) async =>
      recorded.add((error: error, stackTrace: stackTrace, fatal: fatal));
}

/// A reporter whose channel is down: `recordError` rejects.
class _FailingCrashReporter extends _RecordingCrashReporter {
  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) => Future<void>.error(StateError('crash channel down'));
}

void main() {
  const sink = CrashReporterLogSink();

  tearDown(Observability.reset);

  group('CrashReporterLogSink - reporter disabled', () {
    test('drops a warning and an error alike', () async {
      final reporter = _RecordingCrashReporter(enabled: false);
      await Observability.initialize(crashReporter: reporter);

      sink
        ..write(CarinaLogLevel.warning, 'disk almost full')
        ..write(CarinaLogLevel.error, 'write failed');

      expect(reporter.logged, isEmpty);
      expect(reporter.recorded, isEmpty);
    });

    test('drops everything before any reporter is registered', () {
      // The registry still holds its no-op default, whose `isEnabled` is false.
      expect(
        () => sink.write(CarinaLogLevel.error, 'too early'),
        returnsNormally,
      );
    });
  });

  group('CrashReporterLogSink - reporter enabled', () {
    late _RecordingCrashReporter reporter;

    setUp(() async {
      reporter = _RecordingCrashReporter();
      await Observability.initialize(crashReporter: reporter);
    });

    test('records an error with the error and stack it was given', () async {
      final error = Exception('boom');
      final stack = StackTrace.current;

      sink.write(
        CarinaLogLevel.error,
        'write failed',
        error: error,
        stackTrace: stack,
      );
      await pumpEventQueue();

      expect(reporter.recorded, hasLength(1));
      expect(reporter.recorded.single.error, same(error));
      expect(reporter.recorded.single.stackTrace, same(stack));
      expect(reporter.recorded.single.fatal, isFalse);
      expect(reporter.logged, isEmpty);
    });

    test('falls back to the message and the current stack', () async {
      sink.write(CarinaLogLevel.error, 'write failed');
      await pumpEventQueue();

      expect(reporter.recorded, hasLength(1));
      expect(reporter.recorded.single.error, 'write failed');
      expect(reporter.recorded.single.stackTrace, isNotNull);
    });

    test('passes a warning to log verbatim', () {
      // CarinaLogger composes the `[WARNING] … — …` text before the seam, so
      // composing it again here would double the prefix.
      sink.write(
        CarinaLogLevel.warning,
        '[WARNING] disk almost full — No space left',
        error: Exception('No space left'),
      );

      expect(reporter.logged, <String>[
        '[WARNING] disk almost full — No space left',
      ]);
      expect(reporter.recorded, isEmpty);
    });

    test('drops debug and info', () {
      sink
        ..write(CarinaLogLevel.debug, 'parsed in 12ms')
        ..write(CarinaLogLevel.info, 'store opened');

      expect(reporter.logged, isEmpty);
      expect(reporter.recorded, isEmpty);
    });
  });

  test(
    'a rejected recordError does not surface as an unhandled error',
    () async {
      await Observability.initialize(crashReporter: _FailingCrashReporter());

      sink.write(CarinaLogLevel.error, 'write failed');
      await pumpEventQueue();
    },
  );

  test(
    'falls silent after the registry rolls back, with no reinstall',
    () async {
      final reporter = _RecordingCrashReporter();
      await Observability.initialize(crashReporter: reporter);

      Observability.reset();
      sink.write(CarinaLogLevel.error, 'after rollback');
      await pumpEventQueue();

      expect(reporter.recorded, isEmpty);
    },
  );
}
