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
  /// Carina's two domain-free actions, in the order they are listed.
  static const List<CarinaDebugAction> builtIn = [
    CarinaDebugAction(label: 'Fire toasts', panelBuilder: _fireToastsPanel),
    CarinaDebugAction(
      label: 'Locale override',
      panelBuilder: _localeOverridePanel,
    ),
  ];
}

Widget _fireToastsPanel(BuildContext _) => const CarinaFireToastsPanel();

Widget _localeOverridePanel(BuildContext _) =>
    const CarinaLocaleOverridePanel();
