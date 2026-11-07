import 'dart:io';

import 'package:carina_cli/src/proc/inherited_process.dart';
import 'package:test/test.dart';

void main() {
  group('startInherited', () {
    test('completes with the child exit code', () async {
      expect(await startInherited('/bin/sh', ['-c', 'exit 7']), 7);
    });

    test('reports a signalled child as the negated signal number', () async {
      // The fact `carina run`'s 130 mapping rests on: dart:io documents a
      // signalled child as a value in [-255..-1] whose magnitude is the
      // signal, so SIGINT arrives as -2.
      expect(await startInherited('/bin/sh', ['-c', r'kill -INT $$']), -2);
    });

    test('starts the child in the working directory it was given', () async {
      final directory = Directory.systemTemp.createTempSync('carina_inherit_');
      addTearDown(() => directory.deleteSync(recursive: true));
      File('${directory.path}/marker.txt').writeAsStringSync('here');

      // A relative path only resolves when the child really was chdir'd.
      expect(
        await startInherited('/bin/sh', [
          '-c',
          'test -f marker.txt',
        ], workingDirectory: directory.path),
        0,
      );
    });
  });
}
