// New in carina: fablum keeps the same table but has no suite over it, so this
// one is written here rather than ported.
//
// The table is dialect data — how one protocol's catalogues spell a language —
// and the two lookups are the whole of what carina needs from it.
import 'package:carina/opds.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('codeFor', () {
    test('a name the table knows resolves to its code', () {
      expect(OpdsLanguageNames.codeFor('Dutch'), 'nl');
      expect(OpdsLanguageNames.codeFor('English'), 'en');
    });

    test('the match is exact: a catalog writes the name as the table spells '
        'it', () {
      expect(OpdsLanguageNames.codeFor('dutch'), isNull);
      expect(OpdsLanguageNames.codeFor('DUTCH'), isNull);
    });

    test('a name nobody listed is null, never a fallback to English', () {
      expect(OpdsLanguageNames.codeFor('Klingon'), isNull);
      expect(OpdsLanguageNames.codeFor(''), isNull);
    });
  });

  group('nameFor', () {
    test('a code the table knows resolves to its English name', () {
      expect(OpdsLanguageNames.nameFor('nl'), 'Dutch');
    });

    test('a code nobody listed is null', () {
      expect(OpdsLanguageNames.nameFor('xx'), isNull);
    });

    test('every name round-trips through its code', () {
      for (final code in OpdsLanguageNames.codes) {
        expect(
          OpdsLanguageNames.codeFor(OpdsLanguageNames.nameFor(code)!),
          code,
        );
      }
    });
  });

  group('codes', () {
    test('holds all 36 entries', () {
      expect(OpdsLanguageNames.codes, hasLength(36));
    });

    test('every code is an ISO 639-1 pair', () {
      for (final code in OpdsLanguageNames.codes) {
        expect(code, hasLength(2), reason: code);
        expect(code, code.toLowerCase(), reason: code);
      }
    });
  });
}
