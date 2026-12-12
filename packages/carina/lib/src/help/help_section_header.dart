import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// The upper-cased group header both help views render — above a hub section
/// and above a FAQ category.
///
/// One widget rather than two identical blocks: the two views would otherwise
/// drift apart the first time one of them is restyled.
class HelpSectionHeader extends StatelessWidget {
  /// Creates a header reading [title], upper-cased on render.
  const HelpSectionHeader({required this.title, super.key});

  /// Group name. App copy, already localized.
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      left: CarinaSpacing.lg,
      top: CarinaSpacing.lg,
      bottom: CarinaSpacing.xs,
    ),
    child: Text(
      title.toUpperCase(),
      style: CarinaTypography.caption1.copyWith(
        color: context.carinaColors.secondaryLabel,
      ),
    ),
  );
}
