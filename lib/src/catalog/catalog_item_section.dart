import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/typography.dart';

/// One section of an item page: a title, the count where one is meaningful, a
/// chevron, and the rows behind them. Collapsed when the page opens.
///
/// The page has three of these and no other disclosure idiom. The framework's
/// [ExpansionTile] animates, turns the chevron and carries the semantics; this
/// strips Material's padding and dividers and applies the page's own type.
class CatalogItemSection extends StatelessWidget {
  /// Draws [children] behind [title].
  const CatalogItemSection({
    required this.title,
    required this.children,
    super.key,
    this.count,
  });

  /// The section's own heading, already localized.
  final String title;

  /// How many rows are behind the header, drawn beside the title. Null where a
  /// count says nothing — a description is one block, not a list.
  final int? count;

  /// What the section holds. Built only while the section is open:
  /// [ExpansionTile] defaults to `maintainState: false`, so a shut section is
  /// absent from the tree rather than merely off screen.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return ExpansionTile(
      title: Text(
        count == null ? title : '$title ($count)',
        style: CarinaTypography.headline.copyWith(color: colors.label),
      ),
      // Material's own list-tile metrics and its expanded dividers would make
      // these sections look unlike every other block on a page laid out with
      // the design system's spacing.
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      iconColor: colors.secondaryLabel,
      collapsedIconColor: colors.secondaryLabel,
      children: children,
    );
  }
}
