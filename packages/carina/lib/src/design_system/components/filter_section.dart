import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// Collapses its child behind a tappable label row.
///
/// The header shows the label, an optional summary of the current value and a
/// chevron; tapping it toggles [child] through an [AnimatedSize].
///
/// [currentValueLabel] is a callback rather than a string so the summary
/// re-reads its value when the section collapses — a value changed inside the
/// expanded section is current the moment the summary comes back.
class CarinaFilterSection extends StatefulWidget {
  /// Creates one collapsible section.
  const CarinaFilterSection({
    required this.label,
    required this.child,
    super.key,
    this.currentValueLabel,
    this.initiallyExpanded = false,
  });

  /// Header text, already localized.
  final String label;

  /// What the section hides.
  final Widget child;

  /// Summary of the current value, shown only while collapsed.
  final String Function(BuildContext)? currentValueLabel;

  /// Whether the section starts open.
  final bool initiallyExpanded;

  @override
  State<CarinaFilterSection> createState() => _CarinaFilterSectionState();
}

class _CarinaFilterSectionState extends State<CarinaFilterSection> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: CarinaSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: CarinaSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.label,
                      style: CarinaTypography.headline.copyWith(
                        color: colors.label,
                      ),
                    ),
                  ),
                  if (widget.currentValueLabel != null && !_expanded) ...[
                    Text(
                      widget.currentValueLabel!(context),
                      style: CarinaTypography.body.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(width: CarinaSpacing.xs),
                  ],
                  AnimatedRotation(
                    turns: _expanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.chevron_right,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: _expanded ? widget.child : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
