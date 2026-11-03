import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';

/// Design system icon button component.
///
/// Ensures 44pt minimum touch target per Apple HIG guidelines.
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

  /// Called on a tap. Null dims the glyph and disables the button.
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

    if (tooltip != null) {
      return Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        child: Tooltip(message: tooltip, child: button),
      );
    }

    return button;
  }
}
