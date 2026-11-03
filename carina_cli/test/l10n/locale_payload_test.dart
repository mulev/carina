import 'package:carina_cli/src/l10n/locale_payload.dart';
import 'package:test/test.dart';

void main() {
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
