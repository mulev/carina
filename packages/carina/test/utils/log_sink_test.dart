import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaLogLevel', () {
    test('carries exactly the four levels a sink must handle', () {
      // Phase 6's CrashReporterLogSink switches over this set exhaustively.
      // A level added without a matching arm there is a silent drop, so the
      // set is asserted rather than assumed.
      expect(CarinaLogLevel.values, const <CarinaLogLevel>[
        CarinaLogLevel.debug,
        CarinaLogLevel.info,
        CarinaLogLevel.warning,
        CarinaLogLevel.error,
      ]);
    });
  });

  group('NoOpCarinaLogSink', () {
    const sink = NoOpCarinaLogSink();

    test('accepts a bare record at every level', () {
      for (final level in CarinaLogLevel.values) {
        expect(() => sink.write(level, 'message'), returnsNormally);
      }
    });

    test('accepts an error and a stack trace at every level', () {
      final stackTrace = StackTrace.current;
      for (final level in CarinaLogLevel.values) {
        expect(
          () => sink.write(
            level,
            'message',
            error: Exception('boom'),
            stackTrace: stackTrace,
          ),
          returnsNormally,
        );
      }
    });

    test(
      'two instances are identical, so registering it allocates nothing',
      () {
        expect(const NoOpCarinaLogSink(), same(const NoOpCarinaLogSink()));
      },
    );
  });
}
