import 'dart:async';

import 'package:flutter/material.dart';

import '../design_system/components/icon_button.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'viewer_navigator.dart';

/// The viewer's bottom bar: how far through the item the reader is, and the
/// controls that move them.
class ViewerBottomBar extends StatelessWidget {
  /// Reads its disabled states off [navigator] rather than guessing them
  /// from [position].
  const ViewerBottomBar({
    required this.navigator,
    required this.onInteraction,
    super.key,
    this.position,
    this.onContentsTap,
    this.transportRow,
  });

  /// The renderer being driven.
  final ViewerNavigator navigator;

  /// Where the renderer is, or null before it has reported.
  final ViewerPosition? position;

  /// Opens the contents surface. Null removes the button.
  final VoidCallback? onContentsTap;

  /// Called before every other callback here, so pressing a control resets
  /// the auto-hide rather than racing it.
  final VoidCallback onInteraction;

  /// Replaces the navigation row for as long as it is non-null.
  final Widget? transportRow;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final progress = position?.progress ?? 0.0;

    return Stack(
      children: [
        // Painted, never on the hit path: a `ColoredBox` hit-tests opaque, so
        // the background otherwise claimed every point inside the bar, the
        // gaps between the controls included. Every pointer, not only a tap —
        // a drag begun here continues on the content beneath, which is where
        // a scroll or a page turn belongs. The bar has nothing a drag means.
        Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(
              color: colors.secondaryBackground.withValues(alpha: 0.95),
            ),
          ),
        ),
        // The Stack's only non-positioned child, so the bar still sizes to
        // its content.
        Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + CarinaSpacing.sm,
            left: CarinaSpacing.lg,
            right: CarinaSpacing.lg,
            top: CarinaSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Display only: a pointer on the progress readout belongs to
              // the page, not to the bar.
              IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ProgressBar(progress: progress, colors: colors),
                    const SizedBox(height: CarinaSpacing.sm),
                    _PositionText(
                      progress: progress,
                      sectionLabel: position?.sectionLabel,
                      colors: colors,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: CarinaSpacing.md),
              transportRow ??
                  _NavigationRow(
                    navigator: navigator,
                    onContentsTap: onContentsTap,
                    onInteraction: onInteraction,
                    colors: colors,
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress, required this.colors});

  final double progress;
  final CarinaColorScheme colors;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: CarinaRadii.smAll,
    child: TweenAnimationBuilder<double>(
      tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      builder: (context, animatedValue, child) => LinearProgressIndicator(
        value: animatedValue,
        minHeight: 4,
        backgroundColor: colors.fill.withValues(alpha: 0.3),
        valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
      ),
    ),
  );
}

class _PositionText extends StatelessWidget {
  const _PositionText({
    required this.progress,
    required this.sectionLabel,
    required this.colors,
  });

  final double progress;
  final String? sectionLabel;
  final CarinaColorScheme colors;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Text(
          sectionLabel ?? '',
          style: CarinaTypography.caption1.copyWith(
            color: colors.secondaryLabel,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      Text(
        context.carinaL10n.viewerProgressPercent(
          (progress.clamp(0.0, 1.0) * 100).round(),
        ),
        style: CarinaTypography.caption1.copyWith(
          color: colors.secondaryLabel,
          // Tabular figures, so the readout does not jitter as it counts up.
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _NavigationRow extends StatelessWidget {
  const _NavigationRow({
    required this.navigator,
    required this.onContentsTap,
    required this.onInteraction,
    required this.colors,
  });

  final ViewerNavigator navigator;
  final VoidCallback? onContentsTap;
  final VoidCallback onInteraction;
  final CarinaColorScheme colors;

  /// Runs [move] after announcing the interaction, so the bars stay up for
  /// the step the reader just asked for.
  VoidCallback _step(Future<void> Function() move) => () {
    onInteraction();
    unawaited(move());
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    final contentsTap = onContentsTap;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        if (navigator.hasSections)
          CarinaIconButton(
            icon: Icons.skip_previous,
            onPressed: navigator.isAtStart
                ? null
                : _step(navigator.goToPreviousSection),
            color: colors.label,
            tooltip: l10n.viewerPreviousSectionTooltip,
          ),
        CarinaIconButton(
          icon: Icons.chevron_left,
          onPressed: navigator.isAtStart ? null : _step(navigator.goToPrevious),
          color: colors.label,
          tooltip: l10n.viewerPreviousUnitTooltip,
        ),
        if (contentsTap != null)
          CarinaIconButton(
            icon: Icons.list,
            onPressed: () {
              onInteraction();
              contentsTap();
            },
            color: colors.label,
            tooltip: l10n.viewerContentsTooltip,
          ),
        CarinaIconButton(
          icon: Icons.chevron_right,
          onPressed: navigator.isAtEnd ? null : _step(navigator.goToNext),
          color: colors.label,
          tooltip: l10n.viewerNextUnitTooltip,
        ),
        if (navigator.hasSections)
          CarinaIconButton(
            icon: Icons.skip_next,
            onPressed: navigator.isAtEnd
                ? null
                : _step(navigator.goToNextSection),
            color: colors.label,
            tooltip: l10n.viewerNextSectionTooltip,
          ),
      ],
    );
  }
}
