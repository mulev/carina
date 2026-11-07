import 'dart:io';

import 'package:carina/carina.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('carina_log_sink'));
  tearDown(() => root.deleteSync(recursive: true));

  group('openDebugLogSink', () {
    test('an empty directory means no sink', () {
      expect(openDebugLogSink(''), isNull);
    });

    test('creates a missing directory and a timestamped file', () async {
      final directory = Directory('${root.path}/logs/today');
      expect(directory.existsSync(), isFalse);
      await (openDebugLogSink(directory.path)!..writeln('hello')).close();

      final files = directory.listSync().whereType<File>().toList();
      expect(files, hasLength(1));
      expect(
        files.single.uri.pathSegments.last,
        matches(RegExp(r'^\d{8}_\d{6}\.log$')),
      );
      expect(files.single.readAsStringSync(), 'hello\n');
    });

    test('an unwritable path returns null instead of throwing', () {
      final blocker = File('${root.path}/blocker')..writeAsStringSync('x');

      expect(openDebugLogSink('${blocker.path}/logs'), isNull);
    });

    test('an unwritable path reads as a disabled mirror, not a crash', () {
      final blocker = File('${root.path}/blocker')..writeAsStringSync('x');
      final printed = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
      addTearDown(() => debugPrint = original);

      openDebugLogSink('${blocker.path}/logs');

      final line = printed.single;
      // The mirror is a convenience; the launching terminal already has the
      // whole session. A developer who reads `unavailable` goes looking for
      // a failure that is not there (`carina-fqv`).
      expect(line, isNot(contains('unavailable')));
      expect(line, contains('${blocker.path}/logs'));
      expect(line, contains('terminal'));
    });
  });
}
