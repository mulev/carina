import 'package:flutter/widgets.dart';

import '../../l10n/carina_localizations.dart';

/// Replaces individual carina strings without forking the package.
///
/// `Localizations` keeps the first delegate that claims a type, so listing
/// this ahead of [CarinaLocalizations.delegate] makes it win. Everything it
/// does not replace still comes from carina's own ARBs.
class CarinaLocalizationsOverride
    extends LocalizationsDelegate<CarinaLocalizations> {
  /// Creates the delegate from the [wrap] that supplies the replacements.
  const CarinaLocalizationsOverride(this.wrap);

  /// Receives carina's strings for a locale and returns what the app wants
  /// served instead.
  ///
  /// Return a subclass of the matching generated class —
  /// `CarinaLocalizationsEn`, `CarinaLocalizationsDe`, … — overriding only the
  /// getters you want changed, or return the base object unchanged.
  final CarinaLocalizations Function(Locale locale, CarinaLocalizations base)
  wrap;

  @override
  bool isSupported(Locale locale) =>
      CarinaLocalizations.delegate.isSupported(locale);

  /// Wraps whatever the generated delegate answers, **without** making the
  /// answer asynchronous.
  ///
  /// `CarinaLocalizations.delegate.load` returns a `SynchronousFuture`, and
  /// `.then` over one stays synchronous while an `async` method does not.
  /// That matters for every screen under this delegate: `Localizations`
  /// renders nothing until all of its delegates have loaded, so one that
  /// resolves a frame late leaves the whole app blank for that frame — and a
  /// tap in it lands on nothing.
  @override
  Future<CarinaLocalizations> load(Locale locale) => CarinaLocalizations
      .delegate
      .load(locale)
      .then((base) => wrap(locale, base));

  @override
  bool shouldReload(CarinaLocalizationsOverride old) => old.wrap != wrap;
}
