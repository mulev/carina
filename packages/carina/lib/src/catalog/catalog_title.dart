import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';

/// The source's own name, and the chevron that opens the switcher.
///
/// The name is the source's word and is never translated. The chevron is drawn
/// only when [onSwitchSource] is given: a host that cannot switch sources must
/// not show an affordance that does nothing. When it is given, the node says
/// what the button does as well as what it is called.
class CatalogTitle extends StatelessWidget {
  /// Draws [name], with the chevron where a switch is possible.
  const CatalogTitle({
    required this.name,
    super.key,
    this.onSwitchSource,
    this.anchorKey,
  });

  /// The source's own name, as it was saved.
  final String name;

  /// Opens the list of saved sources. Null draws the name alone.
  final VoidCallback? onSwitchSource;

  /// Where the wide-window switcher hangs from, and what a one-time note
  /// points at. Null on a host that presents the switcher as a sheet and has
  /// nothing to anchor.
  final GlobalKey? anchorKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final label = Text(
      name,
      style: CarinaTypography.headline.copyWith(color: colors.label),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    if (onSwitchSource == null) return label;

    return Semantics(
      button: true,
      label: '$name, ${context.carinaL10n.catalogSwitcherTitle}',
      child: InkWell(
        key: anchorKey,
        onTap: onSwitchSource,
        borderRadius: CarinaRadii.smAll,
        // Inside the InkWell, around its child only: the name and the glyph
        // stop announcing after the label, and the tap action the button is
        // activated through stays on the node.
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: CarinaSpacing.minTouchTarget,
              minWidth: CarinaSpacing.minTouchTarget,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: label),
                Icon(Icons.expand_more, color: colors.secondaryLabel),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
