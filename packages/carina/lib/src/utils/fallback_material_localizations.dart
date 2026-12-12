import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Locales Flutter ships no widget strings for, mapped to the nearest covered
/// neighbour. Drop an entry as soon as Flutter adds that locale.
///
/// `GlobalMaterialLocalizations` covers the 82 languages in
/// `kMaterialSupportedLanguages`. Luxembourgish and Maltese are not among
/// them. An app that lists either in `supportedLocales` and supplies no
/// delegate for them throws on the *first* `MaterialApp` build — "A
/// MaterialLocalizations delegate that supports the lb locale was not found" —
/// so the app never opens at all for anyone whose phone is set to either
/// language.
///
/// An app's own strings are unaffected; what is missing is the framework's own
/// furniture — the date picker's month names, the text selection menu,
/// "Cancel" in a Cupertino dialog.
///
/// Luxembourgish borrows German, which Luxembourg uses as a written language.
/// Maltese borrows British rather than plain English: these delegates carry
/// date order and the date-entry hint, and plain `en` means `en_US`, which
/// would show Malta `mm/dd/yyyy` and read a typed 03/10/2026 as 10 March.
/// `en_GB` gives `dd/mm/yyyy`, which is what Malta writes. It also moves the
/// week to Monday-first where CLDR has Malta on Sunday — the lesser of the two
/// errors, and only visible once a calendar is on screen.
const Map<String, Locale> _fallbacks = {
  'lb': Locale('de'),
  'mt': Locale('en', 'GB'),
};

/// Serves [GlobalMaterialLocalizations] for a locale Flutter has no strings
/// for.
class FallbackMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  /// Creates the delegate. Const, so it costs nothing to list.
  const FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      _fallbacks.containsKey(locale.languageCode);

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      GlobalMaterialLocalizations.delegate.load(
        _fallbacks[locale.languageCode]!,
      );

  @override
  bool shouldReload(FallbackMaterialLocalizationsDelegate old) => false;
}

/// Serves [GlobalCupertinoLocalizations] for a locale Flutter has no strings
/// for.
class FallbackCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  /// Creates the delegate. Const, so it costs nothing to list.
  const FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      _fallbacks.containsKey(locale.languageCode);

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      GlobalCupertinoLocalizations.delegate.load(
        _fallbacks[locale.languageCode]!,
      );

  @override
  bool shouldReload(FallbackCupertinoLocalizationsDelegate old) => false;
}
