import 'package:flutter/widgets.dart';

/// Picks the closest supported locale to [locale], falling back to English.
///
/// Matches exactly first (language *and* country), so `pt_BR` reaches the
/// Brazilian strings rather than the European ones, then by language alone, so
/// `de_AT` still reads German. Used as `MaterialApp.localeResolutionCallback`
/// and by any headless entrypoint that has no `MaterialApp` to ask.
Locale resolveLocale(Locale? locale, Iterable<Locale> supportedLocales) {
  if (locale == null) return const Locale('en');

  for (final supported in supportedLocales) {
    if (supported.languageCode == locale.languageCode &&
        supported.countryCode == locale.countryCode) {
      return supported;
    }
  }

  for (final supported in supportedLocales) {
    if (supported.languageCode == locale.languageCode) {
      return supported;
    }
  }

  return const Locale('en');
}
