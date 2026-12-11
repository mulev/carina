import 'package:flutter/widgets.dart';

import 'debug_overlay.dart';
import 'fire_toasts_panel.dart';
import 'locale_override_panel.dart';

/// The debug actions carina itself ships.
///
/// Compose them with the app's own, which own everything domain-specific:
///
/// ```dart
/// CarinaDebugOverlay(
///   actions: [...CarinaDebugActions.builtIn, ...MyAppDebugActions.all(ctx)],
///   child: home,
/// )
/// ```
abstract final class CarinaDebugActions {
  /// Carina's toast gallery.
  static const CarinaDebugAction fireToasts = CarinaDebugAction(
    label: 'Fire toasts',
    panelBuilder: _fireToastsPanel,
  );

  /// Carina's locale switcher.
  static const CarinaDebugAction localeOverride = CarinaDebugAction(
    label: 'Locale override',
    panelBuilder: _localeOverridePanel,
  );

  /// Both of them, in the order they are listed. Named individually above so
  /// an app whose menu has a settled order can place them in it rather than
  /// having carina's two decide where the app's own begin.
  static const List<CarinaDebugAction> builtIn = [fireToasts, localeOverride];
}

Widget _fireToastsPanel(BuildContext _) => const CarinaFireToastsPanel();

Widget _localeOverridePanel(BuildContext _) =>
    const CarinaLocaleOverridePanel();
