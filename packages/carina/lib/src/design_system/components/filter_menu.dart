import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/shadows.dart';
import '../theme/spacing.dart';
import 'anchored_menu_layout.dart';

/// Presents an anchored filter card as a barrier-dismissible route.
///
/// Shown the way Material's own menus are: as a route, dismissed by a tap
/// outside or by the system back gesture. A route rather than a bare
/// `OverlayEntry`, because `Overlay.rearrange` puts every manually inserted
/// entry back on top after a route is pushed — so a card inserted that way
/// outranks any dialog opened from inside it, and swallows the taps meant for
/// it.
///
/// The card hangs off [CarinaFilterMenu.show]'s `buttonPosition` and is
/// clamped inside the screen on both axes, so a button at any edge — including
/// the left edge, where a toolbar's trailing buttons land in right-to-left
/// locales — still opens a fully visible card.
///
/// ```dart
/// CarinaFilterMenu.show(
///   context: context,
///   buttonPosition: position,
///   children: [
///     CarinaFilterSection(label: 'Sort', child: SortOptionList()),
///   ],
/// );
/// ```
class CarinaFilterMenu extends StatelessWidget {
  /// Creates the card itself. Callers use [show].
  const CarinaFilterMenu({required this.children, super.key, this.width});

  /// The card's contents, typically `CarinaFilterSection`s.
  final List<Widget> children;

  /// An explicit card width, for children that have none of their own.
  ///
  /// The card measures its children by default, and a scroll view cannot be
  /// measured — asking a viewport for its intrinsic dimensions is an assertion
  /// in the rendering library, not a layout. A caller whose content scrolls
  /// says how wide it is instead.
  final double? width;

  /// Pushes the card over [context] and returns a callback that dismisses it.
  ///
  /// The callback is a no-op once the route is gone, so a caller may dismiss
  /// the card from outside a user gesture without checking first.
  static VoidCallback show({
    required BuildContext context,
    required Rect buttonPosition,
    required List<Widget> children,
    double? width,
  }) {
    final navigator = Navigator.of(context);
    final route = _CarinaFilterMenuRoute(
      buttonPosition: buttonPosition,
      width: width,
      children: children,
    );
    navigator.push(route);
    return () {
      if (route.isActive) navigator.removeRoute(route);
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: CarinaRadii.lgAll,
        boxShadow: context.carinaShadows.elevated,
      ),
      child: Material(
        elevation: 0,
        borderRadius: CarinaRadii.lgAll,
        color: colors.background,
        child: Padding(
          padding: const EdgeInsets.all(CarinaSpacing.md),
          child: _sized(
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sized(Widget column) => width != null
      ? SizedBox(width: width, child: column)
      : ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 200),
          child: IntrinsicWidth(child: column),
        );
}

/// The card's route: transparent, barrier-dismissible, no transition.
class _CarinaFilterMenuRoute extends PopupRoute<void> {
  _CarinaFilterMenuRoute({
    required this.buttonPosition,
    required this.children,
    this.width,
  });

  final Rect buttonPosition;
  final List<Widget> children;
  final double? width;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => null;

  /// None: a card that is already under the finger does not need announcing.
  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) =>
      // The box fills the route but only hit-tests its child, so taps outside
      // the card reach the barrier underneath and dismiss it.
      CustomSingleChildLayout(
        delegate: CarinaAnchoredMenuLayout(buttonPosition: buttonPosition),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {}, // absorb taps so the barrier does not fire
          child: CarinaFilterMenu(width: width, children: children),
        ),
      );
}
