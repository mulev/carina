import 'dart:ui';

import 'package:carina/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(LocaleNotifier.resetForTesting);

  group('LocaleNotifier', () {
    test('initial locale is null', () {
      expect(LocaleNotifier.instance.locale, isNull);
    });

    test('setLocale updates locale and notifies listeners', () {
      var callCount = 0;
      LocaleNotifier.instance.addListener(() => callCount++);

      const locale = Locale('fr');
      LocaleNotifier.instance.setLocale(locale);

      expect(LocaleNotifier.instance.locale, locale);
      expect(callCount, 1);
    });

    test('setLocale(null) resets to device default', () {
      const locale = Locale('de');
      LocaleNotifier.instance.setLocale(locale);
      expect(LocaleNotifier.instance.locale, locale);

      LocaleNotifier.instance.setLocale(null);
      expect(LocaleNotifier.instance.locale, isNull);
    });

    test('setLocale with same locale does not notify', () {
      var callCount = 0;
      const locale = Locale('es');
      LocaleNotifier.instance.setLocale(locale);

      LocaleNotifier.instance.addListener(() => callCount++);
      LocaleNotifier.instance.setLocale(locale);

      expect(callCount, 0);
    });

    test('resetForTesting creates fresh instance', () {
      const locale = Locale('ja');
      LocaleNotifier.instance.setLocale(locale);
      expect(LocaleNotifier.instance.locale, locale);

      LocaleNotifier.resetForTesting();
      expect(LocaleNotifier.instance.locale, isNull);
    });
  });
}
