import 'dart:io';

import 'package:carina_cli/src/l10n/locale_payload.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('payloadFrom', () {
    test('decodes a file', () {
      final dir = Directory.systemTemp.createTempSync('carina_cli_payload_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final path = p.join(dir.path, 'payload.json');
      File(path).writeAsStringSync('{"fr": {"A": "un"}}');

      expect(payloadFrom(path, () => ''), {
        'fr': {'A': 'un'},
      });
    });

    test('reads stdin when the source is a dash', () {
      expect(payloadFrom('-', () => '{"fr": {}}'), {'fr': <String, Object?>{}});
    });

    test('names the missing file', () {
      expect(
        () => payloadFrom('nope.json', () => ''),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'no payload at nope.json',
          ),
        ),
      );
    });

    test('names the source in a decode failure', () {
      expect(
        () => payloadFrom('-', () => '{'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            startsWith('- is not JSON: '),
          ),
        ),
      );
    });
  });

  group('localeUpdates', () {
    test('accepts a locale map of string values', () {
      expect(
        localeUpdates({
          'fr': {'Chapters': 'Chapitres'},
        }),
        {
          'fr': {'Chapters': 'Chapitres'},
        },
      );
    });

    test('rejects a payload that is not a map', () {
      expect(
        () => localeUpdates(['fr']),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'payload must be {"locale": {"key": "value"}}',
          ),
        ),
      );
    });

    test('rejects a locale whose value is not a map', () {
      expect(
        () => localeUpdates({'fr': 'Chapitres'}),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'fr must map keys to strings',
          ),
        ),
      );
    });

    test('rejects a value that is not a string', () {
      expect(
        () => localeUpdates({
          'fr': {'Chapters': 7},
        }),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'fr.Chapters must be a string',
          ),
        ),
      );
    });
  });
}
