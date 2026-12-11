import 'package:flutter/material.dart';

import '../design_system/components/button.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// One button in a [CarinaDebugButtonRow]: its label, its tap handler, and
/// whether it is drawn filled.
final class CarinaDebugButtonSpec {
  /// Creates a button labelled [label] that calls [onPressed] when tapped.
  ///
  /// Outlined unless [primary] is set.
  const CarinaDebugButtonSpec({
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  /// What the button says.
  final String label;

  /// Invoked on tap.
  final VoidCallback onPressed;

  /// Whether the button is drawn filled rather than outlined.
  final bool primary;
}

/// A row of equal-width debug buttons.
class CarinaDebugButtonRow extends StatelessWidget {
  /// Creates a row rendering one button per entry of [buttons], in order.
  const CarinaDebugButtonRow(this.buttons, {super.key});

  /// The buttons, left to right.
  final List<CarinaDebugButtonSpec> buttons;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < buttons.length; i++) ...[
        if (i > 0) const SizedBox(width: CarinaSpacing.xs),
        Expanded(
          child: buttons[i].primary
              ? CarinaButton.primary(
                  label: buttons[i].label,
                  onPressed: buttons[i].onPressed,
                )
              : CarinaButton.secondary(
                  label: buttons[i].label,
                  onPressed: buttons[i].onPressed,
                ),
        ),
      ],
    ],
  );
}

/// An uppercase section label inside a debug panel.
class CarinaDebugSectionHeader extends StatelessWidget {
  /// Creates a header rendering [title] in upper case.
  const CarinaDebugSectionHeader(this.title, {super.key});

  /// Section name, written in sentence case and uppercased on screen.
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: CarinaSpacing.sm),
    child: Text(
      title.toUpperCase(),
      style: CarinaTypography.caption1.copyWith(
        color: context.carinaColors.secondaryLabel,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    ),
  );
}

/// A label/value pair for a single debug metric.
class CarinaDebugMetricRow extends StatelessWidget {
  /// Creates a row showing [value] opposite [label].
  const CarinaDebugMetricRow(this.label, this.value, {super.key});

  /// What is being measured.
  final String label;

  /// Its current reading, already formatted.
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: CarinaSpacing.xs),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: CarinaTypography.subheadline),
        Text(value, style: CarinaTypography.title3),
      ],
    ),
  );
}
