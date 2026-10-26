import 'package:flutter/widgets.dart';

import '../../l10n/carina_localizations.dart';
import '../../l10n/carina_localizations_en.dart';

/// Carina's own strings — never the app's.
///
/// The getter is `carinaL10n`, not `l10n`. An app that defines its own
/// `extension on BuildContext { AppLocalizations get l10n }` and also imports
/// carina would have two extension members named `l10n` in scope, which Dart
/// reports as an ambiguous extension member access at every call site. A
/// distinct name is the whole fix and it costs nothing.
extension CarinaL10nContext on BuildContext {
  /// Carina's strings for this context's locale, English when no delegate is
  /// registered.
  ///
  /// A framework widget dropped into an app that forgot
  /// `CarinaLocalizations.delegate` renders its label rather than throwing.
  CarinaLocalizations get carinaL10n =>
      CarinaLocalizations.of(this) ?? CarinaLocalizationsEn();
}
