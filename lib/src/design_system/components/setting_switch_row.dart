import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// One settings row: a two-line label beside an adaptive switch.
///
/// [MergeSemantics] is load-bearing. Before it, the wording and the switch
/// announced as two separate nodes, so a screen reader landing on the switch
/// said "switch, off" with nothing naming it.
///
/// The label column is `Expanded` on purpose. The row is as wide as the sheet
/// and the switch is a fixed width, so an unflexed column lays out at its
/// intrinsic width and overflows on any translation longer than the space left
/// over — which is what a 36-rune Belarusian label did to a settings row at
/// 360dp.
///
/// Null [onChanged] disables the row: inert switch, title in tertiary.
class CarinaSettingSwitchRow extends StatelessWidget {
  /// Creates one settings row.
  const CarinaSettingSwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// First line, in body type. Already localized.
  final String title;

  /// Second line, in caption type. Already localized.
  final String subtitle;

  /// Switch position.
  final bool value;

  /// Called with the new position. Null disables the row.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final enabled = onChanged != null;
    return MergeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: CarinaTypography.body.copyWith(
                    color: enabled ? colors.label : colors.tertiaryLabel,
                  ),
                ),
                Text(
                  subtitle,
                  style: CarinaTypography.caption1.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: colors.primary,
          ),
        ],
      ),
    );
  }
}
