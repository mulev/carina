import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// One tappable icon-and-label row of the help hub.
///
/// Public rather than private to the hub so an app building its own support
/// screen gets the same row — same touch target, same chevron rule — without
/// re-deriving it.
class HelpNavigationRow extends StatelessWidget {
  /// Creates a row labelled [label] that runs [onTap].
  const HelpNavigationRow({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
    this.showChevron = true,
  });

  /// Glyph at the leading edge of the row.
  final IconData icon;

  /// Row label. Already localized by whoever passed it.
  final String label;

  /// Runs on a tap.
  final VoidCallback onTap;

  /// False for a row that acts instead of navigating — a chevron on those
  /// promises a screen that never arrives.
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: CarinaSpacing.minTouchTarget,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.secondaryLabel),
              const SizedBox(width: CarinaSpacing.sm),
              Expanded(child: Text(label, style: CarinaTypography.body)),
              if (showChevron)
                Icon(Icons.chevron_right, color: colors.tertiaryLabel),
            ],
          ),
        ),
      ),
    );
  }
}
