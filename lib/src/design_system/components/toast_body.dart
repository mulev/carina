import 'package:flutter/material.dart';

import 'toast_offsets.dart';

/// Lifts a screen's body clear of the space [CarinaToastController] reserves.
///
/// Mirrors what [Scaffold] does for a fixed `SnackBar`, but works with
/// carina's overlay-based floating toast: the padding animates on the toast's
/// own 220ms `easeOutCubic` slide, so body and toast move as one.
///
/// A screen wraps `Scaffold.body` in this widget. A screen that also has a
/// floating action button wraps the button in the same [AnimatedPadding] on
/// [CarinaToastController.instance] — see
/// `docs/03-design-system/bottom-edge-contract.md`.
class CarinaToastBody extends StatelessWidget {
  /// Wraps [child] so it rises with the live toast stack.
  const CarinaToastBody({required this.child, super.key});

  /// The screen body to lift.
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: CarinaToastController.instance,
    builder: (context, height, child) => AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: height),
      child: child,
    ),
    child: child,
  );
}
