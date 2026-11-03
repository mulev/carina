import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/shadows.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'fab.dart';

/// Renders one expanded FAB action as a label pill beside a mini button.
///
/// Three colour states: disabled (half opacity, tertiary label), warning (the
/// warning colour over a 15% tint of itself), and enabled. Both the pill and
/// the button close the FAB before running the action.
class CarinaFabActionRow extends StatelessWidget {
  /// Creates the row for [action].
  const CarinaFabActionRow({
    required this.action,
    required this.onClose,
    super.key,
  });

  /// What this row offers.
  final CarinaFabAction action;

  /// Collapses the expanded FAB.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final shadows = context.carinaShadows;
    final disabled = action.onPressed == null && !action.isWarning;
    final background = action.isWarning
        ? colors.warning.withValues(alpha: 0.15)
        : colors.tertiaryBackground;
    final iconColor = action.isWarning
        ? colors.warning
        : (disabled ? colors.tertiaryLabel : colors.primary);
    final labelColor = action.isWarning
        ? colors.warning
        : (disabled ? colors.tertiaryLabel : colors.label);

    return Opacity(
      key: action.actionKey,
      opacity: disabled ? 0.5 : 1.0,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: _handleTap,
            borderRadius: CarinaRadii.lgAll,
            splashColor: _tint(iconColor, 0.12),
            highlightColor: _tint(iconColor, 0.08),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: CarinaSpacing.md,
                vertical: CarinaSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: CarinaRadii.lgAll,
                boxShadow: shadows.elevated,
              ),
              child: Text(
                action.label,
                style: CarinaTypography.subheadline.copyWith(color: labelColor),
              ),
            ),
          ),
          const SizedBox(width: CarinaSpacing.sm),
          Semantics(
            label: action.label,
            button: !action.isWarning,
            enabled: action.onPressed != null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: shadows.card,
              ),
              child: Material(
                color: background,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: _handleTap,
                  customBorder: const CircleBorder(),
                  splashColor: _tint(
                    action.isWarning ? colors.warning : colors.primary,
                    0.1,
                  ),
                  highlightColor: _tint(
                    action.isWarning ? colors.warning : colors.primary,
                    0.05,
                  ),
                  child: SizedBox(
                    width: CarinaSpacing.minTouchTarget,
                    height: CarinaSpacing.minTouchTarget,
                    child: ExcludeSemantics(
                      child: Icon(action.icon, color: iconColor, size: 20),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  VoidCallback? get _handleTap => action.onPressed == null
      ? null
      : () {
          onClose();
          action.onPressed!();
        };

  Color? _tint(Color color, double alpha) => action.onPressed == null
      ? Colors.transparent
      : color.withValues(alpha: alpha);
}
