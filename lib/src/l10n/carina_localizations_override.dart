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

  @override
  Future<CarinaLocalizations> load(Locale locale) async =>
      wrap(locale, await CarinaLocalizations.delegate.load(locale));

  @override
  bool shouldReload(CarinaLocalizationsOverride old) => old.wrap != wrap;
}
