import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../items/item_kind.dart';
import 'catalog_link.dart';

/// What the app calls the thing behind one link. Carina ships no media-type
/// table, so every word on an acquisition row is the app's.
typedef CatalogLinkLabel = String Function(CatalogLink link);

/// What kind the app says one link is. Null leaves the row without a glyph.
typedef CatalogLinkKind = ItemKind? Function(CatalogLink link);

/// Human-readable size for a link's published byte [length], or null when the
/// source published none — the label then stands alone, with no "unknown" and
/// no placeholder dash.
///
/// Binary units, which is what the numbers read as on a device: 561,102 B →
/// `548 KB`, 24,836,548 B → `23.7 MB`.
String? catalogLinkSize(int? length) {
  if (length == null || length < 0) return null;
  if (length < 1024) return '$length B';
  if (length < 1024 * 1024) return '${(length / 1024).round()} KB';
  return '${(length / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// The label for one link: the source's own title where it wrote one that is a
/// label, and the app's word for the link where it did not.
///
/// A source that writes a *sentence* into the title — "Download the EPUB file
/// for your e-reader", "Cliquez ici pour télécharger." — did not publish a
/// label, and putting a sentence in a row beside a size reads as prose rather
/// than as a choice. The test is deliberately crude and has to stay that way:
/// more than five words, or ending in `.`, `!` or `?`.
String catalogLinkLabel(CatalogLink link, CatalogLinkLabel labelOf) {
  final title = link.title?.trim();
  if (title == null || title.isEmpty) return labelOf(link);
  final sentenceShaped =
      title.split(RegExp(r'\s+')).length > 5 ||
      RegExp(r'[.!?]$').hasMatch(title);
  return sentenceShaped ? labelOf(link) : title;
}

/// One acquisition link, as the source's own label and the size it published.
///
/// Size units are abbreviations and are not translated, the same decision a
/// format name already carries.
class CatalogAcquisitionRow extends StatelessWidget {
  /// Draws [link] as a row the app labels.
  const CatalogAcquisitionRow({
    required this.link,
    required this.labelOf,
    super.key,
    this.kindOf,
    this.onTap,
  });

  /// The link the source published.
  final CatalogLink link;

  /// The app's word for this link's media type.
  final CatalogLinkLabel labelOf;

  /// The app's kind for this link. Null draws no glyph.
  final CatalogLinkKind? kindOf;

  /// Starts an acquire for this file. Null on the row that only names the file
  /// the page's own button would take.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final size = catalogLinkSize(link.length);
    final kind = kindOf?.call(link);
    // A Wrap, not a Row: two Flexible siblings split a row evenly however
    // little each needs, which leaves a long label a few points beside the
    // size. A Wrap bounds each child at the row's width and moves the size to
    // a second line when the label fills the first.
    final row = Wrap(
      spacing: CarinaSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (kind?.icon case final icon?)
          Icon(icon, size: 16, color: colors.secondaryLabel),
        Text(
          catalogLinkLabel(link, labelOf),
          // Three, because the chosen file's row sits beside the cover where
          // the column is narrow, and a source's longest label needs far more
          // than one line there.
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: CarinaTypography.subheadline.copyWith(color: colors.label),
        ),
        if (size != null) ...[
          Text(
            '·',
            style: CarinaTypography.subheadline.copyWith(
              color: colors.tertiaryLabel,
            ),
          ),
          Text(
            size,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: CarinaTypography.subheadline.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
        ],
      ],
    );

    final tap = onTap;
    if (tap == null) return row;
    return GestureDetector(
      onTap: tap,
      behavior: HitTestBehavior.opaque,
      // A floor, not a height: a label over two lines with the size on a third
      // needs more than a touch target, and a fixed one clips them.
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: CarinaSpacing.minTouchTarget,
        ),
        child: Align(alignment: AlignmentDirectional.centerStart, child: row),
      ),
    );
  }
}
