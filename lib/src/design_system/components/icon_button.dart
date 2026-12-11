import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';

/// Design system icon button component.
///
/// Ensures 44pt minimum touch target per Apple HIG guidelines.
///
/// A disabled button is inert, not merely unresponsive: it leaves the hit
/// path for every pointer, so a tap where it sits — or a drag begun there —
/// reaches whatever is painted beneath, which is what chrome drawn over
/// content needs.
class CarinaIconButton extends StatelessWidget {
  /// Creates a tappable glyph inside a [CarinaSpacing.minTouchTarget] square.
  const CarinaIconButton({
    required this.icon,
    required this.onPressed,
    super.key,
    this.color,
    this.size = 24,
    this.tooltip,
  });

  /// Glyph drawn in the centre of the touch target.
  final IconData icon;

  /// Called on a tap. Null dims the glyph, disables the button and takes it
  /// off the hit path for every pointer, so a tap falls through to what is
  /// beneath, and so does a drag begun over the glyph.
  final VoidCallback? onPressed;

  /// Glyph colour. Defaults to the theme's primary.
  final Color? color;

  /// Glyph size. The touch target stays 44pt whatever this is.
  final double size;

  /// Accessible label and tooltip text. Already localized.
  ///
  /// Null leaves the glyph silent: the button carries no semantics label, so
  /// a caller that wraps it in its own [Semantics] node owns the wording.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? context.carinaColors.primary;

    final button = SizedBox(
      width: CarinaSpacing.minTouchTarget,
      height: CarinaSpacing.minTouchTarget,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(CarinaSpacing.minTouchTarget / 2),
          splashColor: effectiveColor.withValues(alpha: 0.1),
          highlightColor: effectiveColor.withValues(alpha: 0.05),
          child: Center(
            child: ExcludeSemantics(
              child: Icon(
                icon,
                size: size,
                color: onPressed != null
                    ? effectiveColor
                    : effectiveColor.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    );

    // Off the hit path while the button cannot act, so a pointer where it
    // sits reaches whatever is painted beneath it. Every pointer, not only a
    // tap: [IgnorePointer] takes the subtree out of the hit test, so a drag
    // begun over a dimmed glyph continues on the content under the chrome,
    // where a scroll that starts there belongs. [InkWell] builds a
    // `GestureDetector` carrying `HitTestBehavior.opaque` whatever its
    // callback, and [Tooltip] adds a `Listener` of its own, so a disabled
    // glyph otherwise claims its 44pt box and denies the surface beneath
    // every pointer that lands in it.
    final inert = IgnorePointer(
      ignoring: onPressed == null,
      child: tooltip == null
          ? button
          : Tooltip(message: tooltip, child: button),
    );

    // The semantics node stays at the widget's root, above the wrapper.
    // [IgnorePointer] keeps the nodes beneath it — it blocks their actions
    // rather than dropping them — but a node below the wrapper is no longer
    // where a caller reading this button's semantics finds it.
    if (tooltip != null) {
      return Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        child: inert,
      );
    }

    return inert;
  }
}
