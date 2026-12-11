import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// Visual styles for [CarinaChip].
enum CarinaChipVariant {
  /// Filled primary background, white foreground — legible over cover art.
  coverOverlay,

  /// Tinted primary background, primary foreground — inline metadata badge.
  tintedPrimary,

  /// Neutral secondary background — inline category badge.
  neutral,
}

/// Compact pill badge with an optional leading icon and/or text label.
///
/// Owns all pill styling (padding, color, radius, typography, icon sizing) so
/// callers never hand-roll a `Container` pill. Purely presentational — wrap it
/// in [ExcludeSemantics] / a parent [Semantics] node when the surrounding
/// widget manages accessibility (e.g. item cards).
class CarinaChip extends StatelessWidget {
  /// Creates a pill carrying [label], [icon], or both.
  const CarinaChip({
    super.key,
    this.label,
    this.icon,
    this.variant = CarinaChipVariant.neutral,
    this.liveDot = false,
  }) : assert(
         label != null || icon != null,
         'CarinaChip needs a label or icon',
       ),
       assert(!liveDot || icon != null, 'liveDot requires an icon');

  /// Text shown inside the pill.
  final String? label;

  /// Leading icon shown before the label.
  final IconData? icon;

  /// Visual style of the pill.
  final CarinaChipVariant variant;

  /// Key for the live-dot indicator (used by tests).
  static const liveDotKey = Key('carina_chip_live_dot');

  /// Overlays a small "live" dot on [icon] — e.g. streamed audio playing over
  /// the network. Requires [icon].
  final bool liveDot;

  static const double _iconSize = 12;
  static const double _verticalPadding = 2;

  /// Height of the pill at [scaler]: the vertical padding over the taller of
  /// the icon glyph and the label's line box. Callers that reserve room for a
  /// chip before it is laid out use this instead of copying the padding
  /// arithmetic.
  static double heightFor(TextScaler scaler) =>
      _verticalPadding * 2 +
      math.max(
        _iconSize,
        CarinaTypography.fixedLineHeightOf(CarinaTypography.caption2, scaler),
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final (bg, fg, radius, hPad, weight) = _style(colors);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: hPad,
        vertical: _verticalPadding,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: radius),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) _buildIcon(fg, colors, bg),
          if (icon != null && label != null) const SizedBox(width: 2),
          if (label != null)
            Text(
              label!,
              style: CarinaTypography.caption2.copyWith(
                color: fg,
                fontWeight: weight,
                height: CarinaTypography.fixedLineHeight,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIcon(Color fg, CarinaColorScheme colors, Color bg) {
    final glyph = Icon(icon, color: fg, size: _iconSize);
    if (!liveDot) return glyph;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        glyph,
        Positioned(
          top: -1,
          right: -1,
          child: Container(
            key: liveDotKey,
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colors.systemGreen,
              shape: BoxShape.circle,
              border: Border.all(
                color: Color.alphaBlend(bg, colors.background),
                width: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  (Color, Color, BorderRadius, double, FontWeight?) _style(
    CarinaColorScheme colors,
  ) {
    switch (variant) {
      case CarinaChipVariant.coverOverlay:
        return (
          colors.primary.withValues(alpha: 0.9),
          Colors.white,
          CarinaRadii.smAll,
          CarinaSpacing.xs,
          FontWeight.w600,
        );
      case CarinaChipVariant.tintedPrimary:
        return (
          colors.primary.withValues(alpha: 0.12),
          colors.primary,
          CarinaRadii.lgAll,
          CarinaSpacing.sm,
          null,
        );
      case CarinaChipVariant.neutral:
        return (
          colors.secondaryBackground,
          colors.secondaryLabel,
          CarinaRadii.lgAll,
          CarinaSpacing.sm,
          null,
        );
    }
  }
}
