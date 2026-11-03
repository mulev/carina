import 'package:flutter/material.dart';

import '../../design_system/components/chip.dart';
import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../design_system/theme/spacing.dart';
import '../../design_system/theme/typography.dart';
import '../../items/item_kind.dart';
import 'item_kind_chip.dart';

/// Text column of a collection row: title, subtitle, the kind glyph and file
/// type, the badge, and category chips, stacked in that order.
class ItemRowMetadata extends StatelessWidget {
  /// Creates the text column for the item called [title].
  const ItemRowMetadata({
    required this.title,
    super.key,
    this.subtitle,
    this.summary,
    this.fileType,
    this.kind,
    this.showsLiveDot = false,
    this.badgeLabel,
    this.categories = const [],
    this.categoryActions = const {},
  });

  /// The item's name.
  final String title;

  /// The line under the title — author, species, lesson number. Hidden when
  /// null.
  final String? subtitle;

  /// The source's own one-line note about this item — a count ("18 books"), a
  /// description — rendered verbatim. Hidden when null.
  final String? summary;

  /// File type label (e.g. "EPUB (no images)"), hidden when null.
  final String? fileType;

  /// Kind affordance shown as an icon chip before [fileType]. A kind without a
  /// glyph draws no chip.
  final ItemKind? kind;

  /// Overlays the live dot on [kind]'s chip. Per-item delivery state, so the
  /// caller supplies it.
  final bool showsLiveDot;

  /// Short text badge shown as a tinted pill (e.g. "Dutch"), hidden when null.
  final String? badgeLabel;

  /// Category labels; the first three render as neutral chips.
  final List<String> categories;

  /// Tap handlers keyed by category label. A chip whose label is absent here
  /// stays decorative — the row never invents a destination for it.
  final Map<String, VoidCallback> categoryActions;

  /// Key applied to the badge pill.
  static const badgeKey = Key('carina_item_row_badge');

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final showsKindChip = kind?.icon != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The row composes these words into its one label, so saying them
        // again under it is a second announcement. The category chips below
        // are controls, not words, and keep their nodes.
        ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: CarinaTypography.callout.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: CarinaSpacing.xs),
                Text(
                  subtitle!,
                  style: CarinaTypography.subheadline.copyWith(
                    color: colors.secondaryLabel,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (summary != null) ...[
                const SizedBox(height: CarinaSpacing.xs),
                Text(
                  summary!,
                  style: CarinaTypography.footnote.copyWith(
                    color: colors.secondaryLabel,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (fileType != null || showsKindChip) ...[
                const SizedBox(height: CarinaSpacing.xs),
                Row(
                  children: [
                    if (showsKindChip) ...[
                      ItemKindChip(kind: kind!, showsLiveDot: showsLiveDot),
                      const SizedBox(width: CarinaSpacing.xs),
                    ],
                    if (fileType != null)
                      Expanded(
                        child: Text(
                          fileType!,
                          style: CarinaTypography.footnote.copyWith(
                            color: colors.tertiaryLabel,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ],
              if (badgeLabel != null) ...[
                const SizedBox(height: CarinaSpacing.sm),
                CarinaChip(
                  key: badgeKey,
                  label: badgeLabel!,
                  variant: CarinaChipVariant.tintedPrimary,
                ),
              ],
            ],
          ),
        ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: CarinaSpacing.sm),
          Wrap(
            spacing: CarinaSpacing.xs,
            runSpacing: CarinaSpacing.xs,
            children: categories.take(3).map(_categoryChip).toList(),
          ),
        ],
      ],
    );
  }

  Widget _categoryChip(String label) {
    final chip = CarinaChip(label: label, variant: CarinaChipVariant.neutral);
    final onTap = categoryActions[label];
    // A chip that leads nowhere is one of the row's words, and the row already
    // said it; only the ones that lead somewhere are controls.
    if (onTap == null) return ExcludeSemantics(child: chip);
    // The tap target wraps the chip rather than being added to it: CarinaChip
    // stays purely presentational, which is what its own doc comment promises.
    // The action is the role's own, because `excludeSemantics` drops the
    // InkWell's node with it.
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: CarinaRadii.smAll,
        child: chip,
      ),
    );
  }
}
