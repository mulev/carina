import 'package:flutter/material.dart';

import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../design_system/theme/shadows.dart';
import '../../design_system/theme/spacing.dart';
import '../../design_system/theme/typography.dart';
import '../../images/remote_image_cache.dart';
import '../../items/cover_source.dart';
import '../../items/item_kind.dart';
import 'item_row_cover.dart';
import 'item_row_metadata.dart';

/// One item drawn as a full-width row: thumbnail, metadata, trailing slot.
///
/// The shape list views and catalogs use. Like [ItemRowMetadata] it takes
/// plain values, and every user-facing word — the cancel label, the retry
/// tooltip, the kind's name — is the caller's.
class CarinaItemRow extends StatelessWidget {
  /// Creates a row for the item called [title].
  const CarinaItemRow({
    required this.title,
    super.key,
    this.subtitle,
    this.summary,
    this.isLinkOut = false,
    this.linkOutHost,
    this.fileType,
    this.kind,
    this.showsLiveDot = false,
    this.kindSemanticLabel,
    this.cover,
    this.imageCache,
    this.categories = const [],
    this.categoryActions = const {},
    this.badgeLabel,
    this.isNavigation = false,
    this.isDownloading = false,
    this.downloadProgress = 0,
    this.onTap,
    this.trailingWidget,
    this.trailingSemanticLabel,
    this.downloadFailed = false,
    this.onRetry,
    this.onDismiss,
    this.onCancelDownload,
    this.cancelSemanticLabel,
    this.retryTooltip,
    this.retrySemanticLabel,
  });

  /// The item's name.
  final String title;

  /// The line under the title — author, species, publisher. Hidden when null.
  final String? subtitle;

  /// The source's own one-line note about this item, rendered verbatim.
  /// Hidden when null.
  final String? summary;

  /// Whether this row leaves the app: it carries the open-in-new glyph instead
  /// of the chevron.
  final bool isLinkOut;

  /// Host announced for the open-in-new glyph — what a screen-reader user
  /// needs before leaving the app. Null leaves it unlabelled.
  final String? linkOutHost;

  /// File type label (optional, e.g. "EPUB", "PDF").
  final String? fileType;

  /// Kind affordance shown as an icon chip before [fileType]. Null hides it.
  final ItemKind? kind;

  /// Overlays the live dot on [kind]'s chip. Per-item delivery state, as on
  /// the tile — forwarded straight to [ItemRowMetadata].
  final bool showsLiveDot;

  /// Announced for [kind] (e.g. "Audiobook"). Null leaves the chip
  /// unlabelled for screen readers.
  final String? kindSemanticLabel;

  /// The thumbnail's art. See [ItemRowCover] for the priority order.
  final CoverSource? cover;

  /// Where a remote cover's bytes are read through. Null draws generated art
  /// instead of fetching; carina ships no app-wide cache.
  final RemoteImageCache? imageCache;

  /// Category labels; the first three render as chips.
  final List<String> categories;

  /// Tap handlers keyed by category label. A chip whose label is absent here
  /// stays decorative — the row never invents a destination for it.
  final Map<String, VoidCallback> categoryActions;

  /// Short text badge shown as a distinct pill (e.g. "Dutch").
  final String? badgeLabel;

  /// Whether this row leads somewhere rather than being an item: it shows the
  /// chevron, and an empty cover becomes a folder glyph.
  final bool isNavigation;

  /// Whether a download is in progress.
  final bool isDownloading;

  /// Download progress, 0.0 to 1.0.
  final double downloadProgress;

  /// Called when the row is tapped.
  final VoidCallback? onTap;

  /// Widget rendered in the trailing slot when [isDownloading] is false. Takes
  /// priority over the link-out glyph and the navigation chevron.
  final Widget? trailingWidget;

  /// Announced for [trailingWidget] — the owned mark, the unlock badge.
  /// Folded into the row's one label, because a mark that is only a colour or
  /// a glyph is not a mark.
  final String? trailingSemanticLabel;

  /// Whether the download for this item has failed and awaits retry/dismiss.
  final bool downloadFailed;

  /// Called when the user taps retry on a failed download.
  final VoidCallback? onRetry;

  /// Called when the user dismisses a failed download.
  final VoidCallback? onDismiss;

  /// Called when the user cancels an in-progress download. Null shows no
  /// cancel affordance.
  final VoidCallback? onCancelDownload;

  /// Announced for the cancel affordance on an in-flight or failed download.
  final String? cancelSemanticLabel;

  /// Tooltip on the retry affordance of a failed download.
  final String? retryTooltip;

  /// Announced for the retry affordance of a failed download.
  final String? retrySemanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final shadows = context.carinaShadows;
    // The row says the source's words once, in the order the tile uses.
    // `fileType` and `categories` stay out on purpose: the kind's name already
    // says EPUB or Audiobook, and three category chips read as noise at the
    // head of every row.
    final semanticParts = <String>[
      title,
      ?subtitle,
      ?kindSemanticLabel,
      ?badgeLabel,
      ?trailingSemanticLabel,
    ];
    return Semantics(
      label: semanticParts.join(', '),
      button: onTap != null,
      enabled: onTap != null,
      child: Container(
        decoration: BoxDecoration(
          color: colors.secondaryBackground,
          borderRadius: CarinaRadii.mdAll,
          boxShadow: shadows.card,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: CarinaRadii.mdAll,
            child: Padding(
              padding: const EdgeInsets.all(CarinaSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ItemRowCover(
                    title: title,
                    cover: cover,
                    isNavigation: isNavigation,
                    imageCache: imageCache,
                  ),
                  const SizedBox(width: CarinaSpacing.md),
                  Expanded(
                    child: ItemRowMetadata(
                      title: title,
                      subtitle: subtitle,
                      summary: summary,
                      fileType: fileType,
                      kind: kind,
                      showsLiveDot: showsLiveDot,
                      badgeLabel: badgeLabel,
                      categories: categories,
                      categoryActions: categoryActions,
                    ),
                  ),
                  if (downloadFailed)
                    _buildFailedIndicator(colors)
                  else if (isDownloading)
                    _buildProgressIndicator(colors)
                  else if (trailingWidget != null)
                    ExcludeSemantics(child: trailingWidget!)
                  else if (isLinkOut)
                    Semantics(
                      label: linkOutHost,
                      container: true,
                      child: Icon(
                        Icons.open_in_new,
                        color: colors.tertiaryLabel,
                      ),
                    )
                  else if (isNavigation)
                    Icon(Icons.chevron_right, color: colors.tertiaryLabel),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator(CarinaColorScheme colors) {
    final indicator = _buildProgressRing(
      colors.primary,
      downloadProgress > 0
          ? Text(
              '${(downloadProgress * 100).toInt()}%',
              style: CarinaTypography.caption2.copyWith(color: colors.primary),
            )
          : const SizedBox.shrink(),
    );
    if (onCancelDownload == null) return indicator;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        indicator,
        Semantics(
          label: cancelSemanticLabel,
          button: true,
          child: IconButton(
            icon: Icon(Icons.close_rounded, color: colors.secondaryLabel),
            onPressed: onCancelDownload,
          ),
        ),
      ],
    );
  }

  Widget _buildFailedIndicator(CarinaColorScheme colors) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        label: retrySemanticLabel,
        button: true,
        child: Tooltip(
          message: retryTooltip ?? '',
          child: InkWell(
            onTap: onRetry,
            borderRadius: BorderRadius.circular(CarinaSpacing.minTouchTarget),
            child: _buildProgressRing(
              colors.destructive,
              Icon(
                Icons.refresh_rounded,
                size: CarinaSpacing.md,
                color: colors.destructive,
              ),
            ),
          ),
        ),
      ),
      Semantics(
        label: cancelSemanticLabel,
        button: true,
        child: IconButton(
          icon: Icon(Icons.close_rounded, color: colors.tertiaryLabel),
          onPressed: onDismiss,
        ),
      ),
    ],
  );

  Widget _buildProgressRing(Color color, Widget child) => SizedBox(
    width: CarinaSpacing.minTouchTarget,
    height: CarinaSpacing.minTouchTarget,
    child: Stack(
      alignment: Alignment.center,
      children: [
        CircularProgressIndicator(
          value: downloadProgress > 0 ? downloadProgress : null,
          strokeWidth: 2,
          color: color,
        ),
        child,
      ],
    ),
  );
}
