import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/shadows.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'chip.dart';
import 'loading_indicator.dart';

/// Stands in for one grid cell while its item loads.
///
/// Three cover states, resolved in this order: [failed] renders a destructive
/// frozen ring with a retry target and a corner dismiss; a non-null [progress]
/// with [onCancelDownload] renders the spinner plus a corner cancel;
/// otherwise the plain spinner, determinate with a percentage once [progress]
/// rises above zero.
///
/// Every string is the caller's. Carina owns that a failed download offers
/// retry; the app owns what retry is called.
class CarinaSkeletonCard extends StatelessWidget {
  /// Creates a placeholder for a cell [coverAspectRatio] wide over tall.
  const CarinaSkeletonCard({
    required this.coverAspectRatio,
    required this.loadingLabel,
    super.key,
    this.showSpinner = true,
    this.progress,
    this.failed = false,
    this.retryLabel,
    this.retrySemanticLabel,
    this.cancelLabel,
    this.onRetry,
    this.onDismiss,
    this.onCancelDownload,
  });

  /// Width over height of the cover box.
  ///
  /// A caller hands the placeholder the same constant it gives the real cards
  /// beside it, which is what keeps the two from drifting.
  final double coverAspectRatio;

  /// Announced while the cell is loading.
  final String loadingLabel;

  /// Whether a spinner sits in the middle of the cover.
  final bool showSpinner;

  /// Download progress, 0.0–1.0. Null draws the indeterminate spinner.
  final double? progress;

  /// Whether the download failed and awaits retry or dismissal.
  final bool failed;

  /// Tooltip on the retry target.
  final String? retryLabel;

  /// Announced on the retry target — e.g. "Download failed. Tap to retry."
  final String? retrySemanticLabel;

  /// Announced on the corner cancel and dismiss buttons.
  final String? cancelLabel;

  /// Called when the reader retries a failed download.
  final VoidCallback? onRetry;

  /// Called when the reader dismisses a failed download.
  final VoidCallback? onDismiss;

  /// Called when the reader cancels a download in flight. Null shows no
  /// cancel affordance.
  final VoidCallback? onCancelDownload;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Semantics(
      label: failed ? null : loadingLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: coverAspectRatio,
            child: _cover(context, colors, context.carinaShadows),
          ),
          // A real card's strip starts with a metadata chip row. Reserving it
          // here keeps the bars level with the neighbouring cards' title and
          // author.
          SizedBox(
            height:
                CarinaSpacing.sm +
                CarinaChip.heightFor(MediaQuery.textScalerOf(context)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: CarinaSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(child: _bar(colors, height: 14)),
                  _bar(colors, height: 12, width: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cover(
    BuildContext context,
    CarinaColorScheme colors,
    CarinaShadowScheme shadows,
  ) => Container(
    decoration: BoxDecoration(
      color: colors.secondaryBackground,
      borderRadius: CarinaRadii.mdAll,
      boxShadow: shadows.card,
    ),
    child: _coverContent(context, colors),
  );

  Widget? _coverContent(BuildContext context, CarinaColorScheme colors) {
    if (failed) return _failedOverlay(context, colors);
    if (progress != null && onCancelDownload != null) {
      return Stack(
        children: [
          Center(child: _spinner(colors)),
          _cornerButton(colors.secondaryLabel, onCancelDownload),
        ],
      );
    }
    return showSpinner ? Center(child: _spinner(colors)) : null;
  }

  Widget _spinner(CarinaColorScheme colors) {
    if (progress == null) return const CarinaLoadingIndicator();
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress! > 0 ? progress : null,
            strokeWidth: 2,
            color: colors.primary,
          ),
          if (progress! > 0)
            Text(
              '${(progress! * 100).toInt()}%',
              style: CarinaTypography.caption2.copyWith(color: colors.primary),
            ),
        ],
      ),
    );
  }

  Widget _failedOverlay(BuildContext context, CarinaColorScheme colors) =>
      Stack(
        children: [
          Center(
            child: Semantics(
              label: retrySemanticLabel,
              button: true,
              child: Tooltip(
                message: retryLabel ?? '',
                child: InkWell(
                  onTap: onRetry,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: CarinaSpacing.minTouchTarget,
                    height: CarinaSpacing.minTouchTarget,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: (progress ?? 0) > 0 ? progress : null,
                          strokeWidth: 2,
                          color: colors.destructive,
                        ),
                        Icon(Icons.refresh_rounded, color: colors.destructive),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          _cornerButton(colors.tertiaryLabel, onDismiss),
        ],
      );

  Widget _cornerButton(Color color, VoidCallback? onPressed) => Positioned(
    top: 0,
    right: 0,
    child: Semantics(
      label: cancelLabel,
      button: true,
      child: IconButton(
        icon: Icon(Icons.close_rounded, color: color),
        visualDensity: VisualDensity.compact,
        onPressed: onPressed,
      ),
    ),
  );

  Widget _bar(
    CarinaColorScheme colors, {
    required double height,
    double? width,
  }) => Container(
    height: height,
    width: width ?? double.infinity,
    decoration: BoxDecoration(
      color: colors.separator,
      borderRadius: CarinaRadii.xsAll,
    ),
  );
}
