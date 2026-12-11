import 'dart:io';

import 'package:flutter/material.dart';

import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../design_system/theme/spacing.dart';
import '../../design_system/theme/typography.dart';

/// Height of a dock thumbnail at full (current-unit) scale.
const double pageDockBaseHeight = 80;

/// Width-to-height ratio of a dock thumbnail.
const double pageDockThumbAspect = 0.67;

/// One fisheye-scaled thumbnail in the page dock, optionally labelled with
/// its 1-based unit number beneath the thumb.
class PageDockItem extends StatelessWidget {
  /// Draws the thumbnail for [unitIndex] at [scale].
  const PageDockItem({
    required this.unitIndex,
    required this.imagePath,
    required this.isCurrent,
    required this.showLabel,
    required this.scale,
    required this.animation,
    super.key,
    this.translate = Offset.zero,
  });

  /// Zero-based unit this thumbnail stands for.
  final int unitIndex;

  /// File the app wrote the thumbnail to, or null while it has none.
  final String? imagePath;

  /// Whether this is the unit on screen, which outlines the thumb.
  final bool isCurrent;

  /// Whether to render the unit number beneath the thumb.
  final bool showLabel;

  /// Fisheye scale, applied about the bottom centre so thumbs grow upward.
  final double scale;

  /// Fisheye "part-the-sea" offset for this thumbnail (x pushes it away from
  /// the lens focus, y lifts it). Animates in with the entrance.
  final Offset translate;

  /// The dock's entrance animation, which collapses scale and offset
  /// together.
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    const width = pageDockBaseHeight * pageDockThumbAspect;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final progress = animation.value;
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: translate * progress,
            child: Transform.scale(
              scale: scale * progress,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          imagePath != null
              ? _imageThumb(colors, width)
              : _placeholder(colors, width),
          if (showLabel)
            Padding(
              padding: const EdgeInsets.only(top: CarinaSpacing.xs),
              child: Text(
                '${unitIndex + 1}',
                style: CarinaTypography.caption2.copyWith(color: colors.label),
              ),
            ),
        ],
      ),
    );
  }

  Widget _imageThumb(CarinaColorScheme colors, double width) => Container(
    width: width,
    height: pageDockBaseHeight,
    decoration: BoxDecoration(
      borderRadius: CarinaRadii.xsAll,
      boxShadow: const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
      border: isCurrent ? Border.all(color: colors.primary, width: 2) : null,
    ),
    child: ClipRRect(
      borderRadius: CarinaRadii.xsAll,
      child: Image.file(
        File(imagePath!),
        fit: BoxFit.cover,
        gaplessPlayback: true,
      ),
    ),
  );

  Widget _placeholder(CarinaColorScheme colors, double width) => Container(
    width: width,
    height: pageDockBaseHeight,
    decoration: BoxDecoration(
      color: colors.tertiaryBackground,
      borderRadius: CarinaRadii.xsAll,
      border: isCurrent ? Border.all(color: colors.primary, width: 2) : null,
    ),
    alignment: Alignment.center,
    // The below-thumb label already carries the unit number for adjacent
    // units, so the centred number is shown only when there is no label.
    child: showLabel
        ? null
        : Text(
            '${unitIndex + 1}',
            style: CarinaTypography.caption1.copyWith(color: colors.label),
          ),
  );
}
