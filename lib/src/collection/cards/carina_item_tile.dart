import 'package:flutter/material.dart';

import '../../design_system/components/chip.dart';
import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../design_system/theme/spacing.dart';
import '../../design_system/theme/typography.dart';
import '../../items/cover_source.dart';
import '../../items/item_kind.dart';
import 'item_kind_chip.dart';
import 'item_tile_cover.dart';
import 'item_tile_edit_fields.dart';

/// One item drawn as a cover tile with a metadata strip beneath it.
///
/// Takes plain values, never an item model: the type parameter lives at the
/// collection boundary, and a tile over a model would drag a fixture into
/// every test that pumps one. Every user-facing word is the caller's — carina
/// owns that a long press opens a menu, the app owns what the menu says.
class CarinaItemTile extends StatefulWidget {
  /// Creates a tile for the item called [title].
  const CarinaItemTile({
    required this.title,
    super.key,
    this.subtitle,
    this.cover,
    this.kind,
    this.showsLiveDot = false,
    this.onTap,
    this.onLongPress,
    this.progress,
    this.isCompleted = false,
    this.showDeleteButton = false,
    this.onDelete,
    this.deleteSemanticLabel,
    this.isEditMode = false,
    this.onTitleChanged,
    this.onSubtitleChanged,
    this.onFieldExited,
    this.subtitleHint,
    this.kindSemanticLabel,
    this.badgeLabel,
    this.badgeSemanticLabel,
    this.progressSemanticLabel,
    this.coverKey,
    this.coverPlaceholder,
  });

  /// The item's name. Rendered verbatim — an empty string renders an empty
  /// line, because the fallback word is content and content is the app's.
  final String title;

  /// The line under the title: author, species, lesson number. Null renders an
  /// empty line, which keeps the strip's height stable.
  final String? subtitle;

  /// The cover art. Only [FileCover] draws here; see [ItemTileCover].
  final CoverSource? cover;

  /// The kind whose glyph appears in the metadata strip. Null, or a kind with
  /// no glyph, hides the chip.
  final ItemKind? kind;

  /// Overlays the design system's live dot on the kind chip — the item is
  /// streamed, remote, or otherwise not held locally. Per-item delivery state,
  /// so the caller supplies it; two items of the same kind can differ.
  final bool showsLiveDot;

  /// Called when the tile is tapped.
  final VoidCallback? onTap;

  /// Long press opens whatever the app puts behind it. Carina owns the
  /// gesture; the app owns the menu.
  final VoidCallback? onLongPress;

  /// Consumption progress drawn as a strip across the cover's foot, 0.0–1.0.
  /// Carina owns the strip; the app owns the number.
  final double? progress;

  /// Desaturates the cover. The app decides what "done" means for its domain.
  final bool isCompleted;

  /// Whether to show the delete badge.
  final bool showDeleteButton;

  /// Called when the delete badge is tapped.
  final VoidCallback? onDelete;

  /// Announced for the delete badge. Carina owns the affordance; the word is
  /// the app's, in the app's locale.
  final String? deleteSemanticLabel;

  /// Whether the tile shows its two inline editors instead of its text.
  final bool isEditMode;

  /// Called on every keystroke in the title editor.
  final ValueChanged<String>? onTitleChanged;

  /// Called on every keystroke in the subtitle editor.
  final ValueChanged<String>? onSubtitleChanged;

  /// Called when an editor loses focus to a tap outside it.
  final VoidCallback? onFieldExited;

  /// Placeholder shown in the subtitle editor while it is empty.
  final String? subtitleHint;

  /// Announced for [kind] (e.g. "Audiobook", "Succulent"). Null leaves the
  /// chip unlabelled.
  final String? kindSemanticLabel;

  /// Short text badge in the metadata strip (e.g. "NL"). Null hides it.
  final String? badgeLabel;

  /// Full text announced for [badgeLabel] (e.g. "Dutch").
  final String? badgeSemanticLabel;

  /// Announced for [progress] (e.g. "42% read"). Null omits it from the tile's
  /// label — the percentage's wording is the app's vocabulary.
  final String? progressSemanticLabel;

  /// Key applied to the cover container inside [ItemTileCover], so a guidance
  /// tip can spotlight the art without the metadata strip.
  final GlobalKey? coverKey;

  /// Drawn where the art would be when the item has no cover file, or one
  /// that will not decode. Null draws the neutral fill surface alone: what a
  /// missing cover should look like is the app's domain, and a framework that
  /// picked a glyph would be picking one for every app.
  final Widget? coverPlaceholder;

  /// Aspect ratio of the cover. A grid delegate sizes a cell from this and
  /// [stripHeight]; both come from here so the two cannot drift.
  static const double coverAspectRatio = 0.67;

  /// Height of everything below the cover: the chip row (browse mode) or the
  /// two inline editors, plus a two-line title and a one-line subtitle.
  ///
  /// The line boxes are measured from the type scale at the active
  /// [TextScaler] rather than from a laid-out tile, which is why the title and
  /// subtitle pin theirs to [CarinaTypography.fixedLineHeight].
  static double stripHeight(BuildContext context, {bool isEditMode = false}) {
    final scaler = MediaQuery.textScalerOf(context);
    final title =
        CarinaTypography.fixedLineHeightOf(
          CarinaTypography.subheadline,
          scaler,
        ) *
        2;
    final subtitle = CarinaTypography.fixedLineHeightOf(
      CarinaTypography.footnote,
      scaler,
    );
    if (isEditMode) {
      // Edit mode hides the chips and shows two dense TextFields, each with
      // CarinaSpacing.xs above and below. It also shows the delete badge,
      // whose inset adds CarinaSpacing.sm above the cover and narrows it by
      // the same amount — and a narrower cover is a shorter one. The delegate
      // sizes the cover from the full tile width, so that loss is credited
      // back here.
      const badgeInset = CarinaSpacing.sm - CarinaSpacing.sm / coverAspectRatio;
      return CarinaSpacing.sm +
          title +
          subtitle +
          CarinaSpacing.xs * 4 +
          badgeInset;
    }
    return CarinaSpacing.sm +
        CarinaChip.heightFor(scaler) +
        CarinaSpacing.sm +
        title +
        subtitle;
  }

  @override
  State<CarinaItemTile> createState() => _CarinaItemTileState();
}

class _CarinaItemTileState extends State<CarinaItemTile> {
  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final subtitle = widget.subtitle ?? '';
    // Only the words the caller handed over: the tile never invents
    // vocabulary, which is why there is no "Unknown" anywhere below.
    final semanticParts = <String>[
      title,
      if (subtitle.isNotEmpty) subtitle,
      ?widget.kindSemanticLabel,
      ?widget.badgeSemanticLabel,
      ?widget.progressSemanticLabel,
    ];
    final isInteractive = widget.onTap != null || widget.onLongPress != null;

    return Semantics(
      label: semanticParts.join(', '),
      button: isInteractive,
      enabled: isInteractive,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          borderRadius: CarinaRadii.mdAll,
          child: Padding(
            padding: widget.showDeleteButton
                ? const EdgeInsets.only(
                    left: CarinaSpacing.sm,
                    top: CarinaSpacing.sm,
                  )
                : EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: CarinaItemTile.coverAspectRatio,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ItemTileCover(
                        cover: widget.cover,
                        progress: widget.progress,
                        isCompleted: widget.isCompleted,
                        coverKey: widget.coverKey,
                        placeholder: widget.coverPlaceholder,
                      ),
                      if (widget.showDeleteButton)
                        Positioned(
                          top: -8,
                          left: -8,
                          child: _buildDeleteButton(context),
                        ),
                    ],
                  ),
                ),
                if (!widget.isEditMode &&
                    (widget.kind?.icon != null || widget.badgeLabel != null))
                  _buildChipRow(context),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: CarinaSpacing.sm),
                    child: widget.isEditMode
                        ? ItemTileEditFields(
                            title: title,
                            subtitle: subtitle,
                            onTitleChanged: widget.onTitleChanged,
                            onSubtitleChanged: widget.onSubtitleChanged,
                            onFieldExited: widget.onFieldExited,
                            subtitleHint: widget.subtitleHint,
                          )
                        : _buildText(context, title, subtitle),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChipRow(BuildContext context) {
    final kind = widget.kind;
    final badgeLabel = widget.badgeLabel;
    final showsKindChip = kind?.icon != null;
    return Padding(
      padding: const EdgeInsets.only(top: CarinaSpacing.sm),
      child: ExcludeSemantics(
        child: SizedBox(
          height: CarinaChip.heightFor(MediaQuery.textScalerOf(context)),
          child: Row(
            children: [
              if (showsKindChip)
                ItemKindChip(kind: kind!, showsLiveDot: widget.showsLiveDot),
              if (showsKindChip && badgeLabel != null)
                const SizedBox(width: CarinaSpacing.xs),
              if (badgeLabel != null)
                CarinaChip(
                  label: badgeLabel,
                  variant: CarinaChipVariant.neutral,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildText(BuildContext context, String title, String subtitle) =>
      ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: CarinaTypography.subheadline.copyWith(
                  fontWeight: FontWeight.w600,
                  height: CarinaTypography.fixedLineHeight,
                ),
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CarinaTypography.footnote.copyWith(
                color: context.carinaColors.secondaryLabel,
                height: CarinaTypography.fixedLineHeight,
              ),
            ),
          ],
        ),
      );

  Widget _buildDeleteButton(BuildContext context) {
    final colors = context.carinaColors;
    return SizedBox(
      width: CarinaSpacing.minTouchTarget,
      height: CarinaSpacing.minTouchTarget,
      child: Semantics(
        button: true,
        enabled: widget.onDelete != null,
        label: widget.deleteSemanticLabel,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkResponse(
            onTap: widget.onDelete,
            radius: CarinaSpacing.minTouchTarget / 2,
            customBorder: const CircleBorder(),
            child: Center(
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: colors.destructive,
                  shape: BoxShape.circle,
                ),
                child: const ExcludeSemantics(
                  child: Icon(Icons.remove, color: Colors.white, size: 16),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
