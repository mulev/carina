// Phase 4 owns resolveLocale; this suite owns the claim that carina's real
// 51-locale set behaves when it is the list being resolved against.
import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const supported = CarinaLocalizations.supportedLocales;

  group('Locale resolution', () {
    test('exact regional match: pt_BR → pt_BR (not pt)', () {
      final resolved = resolveLocale(const Locale('pt', 'BR'), supported);
      expect(
        resolved,
        equals(const Locale('pt', 'BR')),
        reason: 'a pt_BR device should resolve to pt_BR, not pt',
      );
    });

    test('language-only fallback: de_AT → de', () {
      final resolved = resolveLocale(const Locale('de', 'AT'), supported);
      expect(
        resolved,
        equals(const Locale('de')),
        reason:
            'a de_AT device should fall back to de when de_AT is not supported',
      );
    });

    test('unknown locale → en', () {
      final resolved = resolveLocale(const Locale('sw'), supported);
      expect(
        resolved,
        equals(const Locale('en')),
        reason: 'an unsupported locale should fall back to en',
      );
    });

    test('null locale → en', () {
      expect(resolveLocale(null, supported), equals(const Locale('en')));
    });
  });
}
