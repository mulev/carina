import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_item_section.dart';
import 'catalog_link.dart';

/// The ways out of an item — the source's own related links — as tappable rows
/// inside the page's one disclosure.
///
/// Titles are the source's words and are drawn verbatim, trailing ellipsis
/// included. A source that published none draws nothing, so a page never
/// carries an empty section, and a link the source left untitled is not drawn:
/// carina has no word to put in its place.
class CatalogWaysOutSection extends StatelessWidget {
  /// Draws [waysOut] as rows.
  const CatalogWaysOutSection({
    required this.waysOut,
    required this.onOpen,
    super.key,
  });

  /// De-duplicated ways out, in the source's order.
  final List<CatalogLink> waysOut;

  /// Called with the tapped link. The host navigates; this does not.
  final void Function(CatalogLink link) onOpen;

  @override
  Widget build(BuildContext context) {
    final titled = [
      for (final link in waysOut)
        if (link.title case final title?) (link: link, title: title),
    ];
    if (titled.isEmpty) return const SizedBox.shrink();

    return Padding(
      // The gap belongs to the section, so a page whose source published no
      // way out has no trailing hole where one would have been.
      padding: const EdgeInsets.only(top: CarinaSpacing.md),
      child: CatalogItemSection(
        title: context.carinaL10n.catalogMoreFromSource,
        count: titled.length,
        children: [
          for (final way in titled)
            _row(context, way.title, () => onOpen(way.link)),
        ],
      ),
    );
  }

  /// One row: the label the source wrote, a chevron, and a button role
  /// carrying that same label and its action.
  ///
  /// The action is the role's own: `excludeSemantics` drops the subtree the
  /// [InkWell] contributed one to, so without it the screen reader's activate
  /// gesture does nothing.
  Widget _row(BuildContext context, String label, VoidCallback onTap) =>
      Semantics(
        button: true,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: CarinaSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: CarinaTypography.body.copyWith(
                        color: context.carinaColors.label,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: context.carinaColors.secondaryLabel,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
