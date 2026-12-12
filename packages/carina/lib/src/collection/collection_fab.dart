import 'package:flutter/material.dart';

import '../design_system/components/fab.dart';
import '../design_system/components/toast_offsets.dart';
import '../l10n/carina_l10n_context.dart';

/// One way an item enters the collection.
///
/// What the row does is entirely the app's: carina reads only
/// [requiresNetwork], which is what lets it dim the rows that cannot work
/// while the device is offline.
@immutable
class CollectionAddAction {
  /// Declares a way in.
  const CollectionAddAction({
    required this.icon,
    required this.label,
    required this.onInvoke,
    this.subtitle,
    this.requiresNetwork = false,
  });

  /// Glyph on the mini button.
  final IconData icon;

  /// Row text, already localized.
  final String label;

  /// What the row does.
  final VoidCallback onInvoke;

  /// A second line, for a surface with room for one — an empty state offering
  /// the same ways in, so the two can never drift apart.
  final String? subtitle;

  /// Whether the row needs a connection. Carina dims it while there is none.
  final bool requiresNetwork;
}

/// A collection's add button: the actions an app offers, gated on
/// connectivity and lifted clear of the live toast stack.
///
/// The lift lives here rather than in [CarinaFab] for the reason
/// `docs/03-design-system/bottom-edge-contract.md` gives: a design-system FAB
/// that lifted itself would double up inside a body that is already lifting.
/// This widget *is* the screen's wrapper — an app hands it straight to
/// `Scaffold.floatingActionButton` — so it is the right place for it.
class CollectionFab extends StatelessWidget {
  /// Offers [actions], gated on [onlineStream].
  const CollectionFab({
    required this.actions,
    required this.onlineStream,
    required this.initialIsOnline,
    super.key,
  });

  /// Every way into the collection, in the order they are offered.
  final List<CollectionAddAction> actions;

  /// Whether the device is online, over time.
  ///
  /// A plain `Stream<bool>` rather than a service handle, so the button is
  /// testable with a `StreamController` and carries no dependency of its own.
  final Stream<bool> onlineStream;

  /// What to assume until [onlineStream] says otherwise.
  final bool initialIsOnline;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: CarinaToastController.instance,
    builder: (context, reserved, child) => AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: reserved),
      child: child,
    ),
    child: StreamBuilder<bool>(
      stream: onlineStream,
      initialData: initialIsOnline,
      builder: (context, snapshot) {
        final isOnline = snapshot.data ?? true;
        return CarinaFab.expandable(
          semanticLabel: context.carinaL10n.collectionFabOpenActions,
          actions: [
            for (final action in actions)
              CarinaFabAction(
                icon: action.icon,
                label: action.label,
                onPressed: action.requiresNetwork && !isOnline
                    ? null
                    : action.onInvoke,
              ),
            if (!isOnline)
              CarinaFabAction.warning(
                label: context.carinaL10n.collectionOfflineMode,
              ),
          ],
        );
      },
    ),
  );
}
