import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// Button variant types.
enum CarinaButtonVariant {
  /// Filled button with primary color.
  primary,

  /// Outlined/tinted button.
  secondary,

  /// Plain text button.
  text,

  /// Red text for destructive actions.
  destructive,
}

/// Design system button component.
///
/// Provides consistent styling across the app with Apple HIG-inspired design.
class CarinaButton extends StatelessWidget {
  /// Creates a button in [variant], defaulting to [CarinaButtonVariant.primary].
  const CarinaButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = CarinaButtonVariant.primary,
    this.isLoading = false,
    this.icon,
  });

  /// Primary filled button.
  const CarinaButton.primary({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.icon,
  }) : variant = CarinaButtonVariant.primary;

  /// Secondary outlined button.
  const CarinaButton.secondary({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.icon,
  }) : variant = CarinaButtonVariant.secondary;

  /// Plain text button.
  const CarinaButton.text({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.icon,
  }) : variant = CarinaButtonVariant.text;

  /// Destructive text button (red).
  const CarinaButton.destructive({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.icon,
  }) : variant = CarinaButtonVariant.destructive;

  /// Text shown on the button. Already localized.
  final String label;

  /// Called on a tap. Null disables the button.
  final VoidCallback? onPressed;

  /// Visual style of the button.
  final CarinaButtonVariant variant;

  /// Replaces the label with a spinner and disables the button.
  final bool isLoading;

  /// Optional glyph shown before the label.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final colors = context.carinaColors;

    return switch (variant) {
      CarinaButtonVariant.primary => _buildPrimary(colors, effectiveOnPressed),
      CarinaButtonVariant.secondary => _buildSecondary(
        colors,
        effectiveOnPressed,
      ),
      CarinaButtonVariant.text => _buildText(colors, effectiveOnPressed),
      CarinaButtonVariant.destructive => _buildDestructive(
        colors,
        effectiveOnPressed,
      ),
    };
  }

  Widget _buildPrimary(CarinaColorScheme colors, VoidCallback? onPressed) =>
      FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: colors.primary.withValues(alpha: 0.5),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
          minimumSize: const Size(0, CarinaSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: CarinaSpacing.lg,
            vertical: CarinaSpacing.md,
          ),
          textStyle: CarinaTypography.headline,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: _buildChild(Colors.white),
      );

  Widget _buildSecondary(CarinaColorScheme colors, VoidCallback? onPressed) =>
      OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          disabledForegroundColor: colors.primary.withValues(alpha: 0.5),
          minimumSize: const Size(0, CarinaSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: CarinaSpacing.lg,
            vertical: CarinaSpacing.md,
          ),
          textStyle: CarinaTypography.headline,
          side: BorderSide(color: colors.primary.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: _buildChild(colors.primary),
      );

  Widget _buildText(CarinaColorScheme colors, VoidCallback? onPressed) =>
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          disabledForegroundColor: colors.primary.withValues(alpha: 0.5),
          minimumSize: const Size(0, CarinaSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: CarinaSpacing.md,
            vertical: CarinaSpacing.sm,
          ),
          textStyle: CarinaTypography.headline,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: _buildChild(colors.primary),
      );

  Widget _buildDestructive(CarinaColorScheme colors, VoidCallback? onPressed) =>
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: colors.destructive,
          disabledForegroundColor: colors.destructive.withValues(alpha: 0.5),
          minimumSize: const Size(0, CarinaSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: CarinaSpacing.md,
            vertical: CarinaSpacing.sm,
          ),
          textStyle: CarinaTypography.headline,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: _buildChild(colors.destructive),
      );

  Widget _buildChild(Color color) {
    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      );
    }

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: CarinaSpacing.sm),
          Text(label),
        ],
      );
    }

    return Text(label);
  }
}
