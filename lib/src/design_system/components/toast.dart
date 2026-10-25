import 'package:flutter/material.dart';

import 'toast_card.dart';

/// Transient message anchored above the window's bottom edge.
///
/// Built on Flutter's [Overlay] rather than on [SnackBar], so the card always
/// clears the safe area and any docked app content regardless of FAB geometry
/// or scaffold structure. `SnackBarBehavior.floating` lands under an
/// expandable FAB, because such a FAB pre-allocates its full expanded height
/// in the scaffold's layout.
///
/// A screen that shows toasts wraps its body in `CarinaToastBody`, and its
/// floating action button in the matching `AnimatedPadding` — see
/// `docs/03-design-system/bottom-edge-contract.md`.
///
/// Simultaneous toasts stack upward: the first anchors at the bottom, each
/// later one sits above it, separated by `CarinaSpacing.sm`.
abstract final class CarinaToast {
  /// Shows an informational toast in the overlay above [context].
  ///
  /// [onTap] makes the whole message a tappable, underlined link — for a
  /// completion message that opens what it finished. Mutually exclusive with
  /// [action], which renders a separate trailing label. Both dismiss the card
  /// before invoking their callback.
  static void show(
    BuildContext context, {
    required String message,
    VoidCallback? onTap,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 4),
  }) => _insert(
    Overlay.of(context),
    message: message,
    onTap: onTap,
    action: action,
    duration: duration,
    isError: false,
  );

  /// Shows an informational toast on an already-resolved [overlay].
  ///
  /// Use when the surface that started the work may be gone by the time the
  /// toast is due: capture the overlay while that surface is alive, then
  /// report into it once the work finishes.
  static void showIn(
    OverlayState overlay, {
    required String message,
    VoidCallback? onTap,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 4),
  }) => _insert(
    overlay,
    message: message,
    onTap: onTap,
    action: action,
    duration: duration,
    isError: false,
  );

  /// Shows an error toast, rendered in the destructive colour.
  ///
  /// No action: errors here are informational.
  static void showError(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 4),
  }) => _insert(
    Overlay.of(context),
    message: message,
    duration: duration,
    isError: true,
  );

  static void _insert(
    OverlayState overlay, {
    required String message,
    required Duration duration,
    required bool isError,
    VoidCallback? onTap,
    SnackBarAction? action,
  }) {
    // View.of(context).padding, not MediaQuery: MediaQuery.removePadding —
    // which Scaffold applies to FAB children and to dialogs — can zero both
    // padding.bottom and viewPadding.bottom when they are equal (no bottom
    // nav bar). FlutterView.padding is the raw OS inset and is never edited
    // by the widget tree, so the home-indicator height is right wherever
    // show() was called from.
    final view = View.of(overlay.context);
    final bottomInset = view.padding.bottom / view.devicePixelRatio;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => CarinaToastCard(
        message: message,
        isError: isError,
        duration: duration,
        bottomInset: bottomInset,
        onTap: onTap,
        action: action,
        onDismiss: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}
