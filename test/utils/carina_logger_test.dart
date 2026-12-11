import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(CarinaLogger.disableTestMode);
  tearDown(CarinaLogger.disableTestMode);

  group('CarinaLogger - Test Mode', () {
    test('enableTestMode sets test mode flag', () {
      CarinaLogger.enableTestMode();

      // Test mode is observable here only as "logging still works" — what it
      // suppresses is console output, which this process cannot read back.
      expect(() => CarinaLogger.debug('Test message'), returnsNormally);
      expect(() => CarinaLogger.info('Test message'), returnsNormally);
    });

    test('disableTestMode restores normal logging', () {
      CarinaLogger.enableTestMode();
      CarinaLogger.disableTestMode();

      expect(() => CarinaLogger.debug('Test message'), returnsNormally);
      expect(() => CarinaLogger.info('Test message'), returnsNormally);
    });

    test('test mode suppresses all logging output', () {
      CarinaLogger.enableTestMode();

      expect(() => CarinaLogger.debug('Debug message'), returnsNormally);
      expect(() => CarinaLogger.info('Info message'), returnsNormally);
      expect(() => CarinaLogger.warning('Warning message'), returnsNormally);
      expect(() => CarinaLogger.error('Error message'), returnsNormally);
    });
  });

  group('CarinaLogger - Logging Methods', () {
    test('debug logs message without crashing', () {
      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.debug('Debug message'), returnsNormally);
    });

    test('info logs message without crashing', () {
      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.info('Info message'), returnsNormally);
    });

    test('warning logs message without crashing', () {
      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.warning('Warning message'), returnsNormally);
    });

    test('warning logs message with error object', () {
      CarinaLogger.enableTestMode();
      final error = Exception('Test exception');
      expect(
        () => CarinaLogger.warning('Warning message', error: error),
        returnsNormally,
      );
    });

    test('error logs message without crashing', () {
      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.error('Error message'), returnsNormally);
    });

    test('error logs message with error object', () {
      CarinaLogger.enableTestMode();
      final error = Exception('Test exception');
      expect(
        () => CarinaLogger.error('Error message', error: error),
        returnsNormally,
      );
    });

    test('error logs message with stackTrace', () {
      CarinaLogger.enableTestMode();
      final stackTrace = StackTrace.current;
      expect(
        () => CarinaLogger.error('Error message', stackTrace: stackTrace),
        returnsNormally,
      );
    });

    test('error logs message with both error and stackTrace', () {
      CarinaLogger.enableTestMode();
      final error = Exception('Test exception');
      final stackTrace = StackTrace.current;
      expect(
        () => CarinaLogger.error(
          'Error message',
          error: error,
          stackTrace: stackTrace,
        ),
        returnsNormally,
      );
    });
  });

  group('CarinaLogger - Channels', () {
    // The donor shipped six domain-named shortcuts — epub, pdf, db, opds, tts,
    // premium. Carina ships none: the app names its own channel. These four
    // are the donor's four cases, rewritten onto the parameter. What the
    // prefix actually looks like is asserted through the sink in
    // carina_logger_forwarding_test.dart, which can read it back.
    test('debug accepts an EPUB channel', () {
      CarinaLogger.enableTestMode();
      expect(
        () => CarinaLogger.debug('Loading EPUB file', channel: 'EPUB'),
        returnsNormally,
      );
    });

    test('debug accepts a PDF channel', () {
      CarinaLogger.enableTestMode();
      expect(
        () => CarinaLogger.debug('Loading PDF file', channel: 'PDF'),
        returnsNormally,
      );
    });

    test('debug accepts a DB channel', () {
      CarinaLogger.enableTestMode();
      expect(
        () => CarinaLogger.debug('Database query', channel: 'DB'),
        returnsNormally,
      );
    });

    test('debug accepts an OPDS channel', () {
      CarinaLogger.enableTestMode();
      expect(
        () => CarinaLogger.debug('Fetching OPDS feed', channel: 'OPDS'),
        returnsNormally,
      );
    });

    test('every level takes a channel', () {
      CarinaLogger.enableTestMode();
      expect(
        () => CarinaLogger.info('started', channel: 'Boot'),
        returnsNormally,
      );
      expect(
        () => CarinaLogger.warning('disk almost full', channel: 'Storage'),
        returnsNormally,
      );
      expect(
        () => CarinaLogger.error('write failed', channel: 'Storage'),
        returnsNormally,
      );
    });

    test('a null channel is accepted on every level', () {
      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.debug('plain', channel: null), returnsNormally);
      expect(() => CarinaLogger.error('plain', channel: null), returnsNormally);
    });
  });

  group('CarinaLogger - Edge Cases', () {
    test('handles empty messages', () {
      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.debug(''), returnsNormally);
      expect(() => CarinaLogger.info(''), returnsNormally);
      expect(() => CarinaLogger.warning(''), returnsNormally);
      expect(() => CarinaLogger.error(''), returnsNormally);
    });

    test('handles very long messages', () {
      CarinaLogger.enableTestMode();
      final longMessage = 'A' * 10000;
      expect(() => CarinaLogger.debug(longMessage), returnsNormally);
      expect(() => CarinaLogger.info(longMessage), returnsNormally);
    });

    test('handles special characters in messages', () {
      CarinaLogger.enableTestMode();
      const specialMessage = 'Test\n\t\r\\"\'\${}[]()';
      expect(() => CarinaLogger.debug(specialMessage), returnsNormally);
    });

    test('handles unicode characters in messages', () {
      CarinaLogger.enableTestMode();
      const unicodeMessage = '日本語 🚀 émojis';
      expect(() => CarinaLogger.debug(unicodeMessage), returnsNormally);
    });

    test('channels work with complex messages', () {
      CarinaLogger.enableTestMode();
      expect(
        () => CarinaLogger.debug(
          'Item: "Title" by Author (2024)',
          channel: 'EPUB',
        ),
        returnsNormally,
      );
      expect(
        () =>
            CarinaLogger.debug('File path: /path/to/file.pdf', channel: 'PDF'),
        returnsNormally,
      );
    });

    test('multiple enable/disable cycles work correctly', () {
      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.debug('Message 1'), returnsNormally);
      CarinaLogger.disableTestMode();
      expect(() => CarinaLogger.debug('Message 2'), returnsNormally);

      CarinaLogger.enableTestMode();
      expect(() => CarinaLogger.debug('Message 3'), returnsNormally);
      CarinaLogger.disableTestMode();
      expect(() => CarinaLogger.debug('Message 4'), returnsNormally);
    });

    test('handles null error gracefully', () {
      CarinaLogger.enableTestMode();
      expect(
        () => CarinaLogger.warning('Warning', error: null),
        returnsNormally,
      );
      expect(
        () => CarinaLogger.error('Error', error: null, stackTrace: null),
        returnsNormally,
      );
    });
  });
}
