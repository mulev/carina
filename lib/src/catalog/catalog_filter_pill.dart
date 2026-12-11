import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// One filter question, carrying its own answer.
///
/// Three states, two of them drawn here: unanswered is an outline with the
/// question and a chevron, answered is tinted and carries the answer with a
/// cross that drops it in one tap. Absent is not a state of this widget — the
/// row simply does not build it.
///
/// [InputChip] is Flutter's own, so the body already reads as a button and the
/// cross already has a semantics node of its own, named by
/// [InputChip.deleteButtonTooltipMessage]. Nothing here wraps either in a
/// second [Semantics]: that would announce the pill twice.
class CatalogFilterPill extends StatelessWidget {
  /// Draws the question [label] answers.
  const CatalogFilterPill({
    required this.label,
    required this.onPressed,
    super.key,
    this.dropLabel,
    this.onDropped,
  });

  /// What the pill reads: the unanswered string, or the answered one.
  final String label;

  /// The accessible name of the cross — the pill's own unanswered string,
  /// because that is exactly where one tap lands. Null draws no cross and no
  /// tint.
  final String? dropLabel;

  /// Opens this question's picker.
  final VoidCallback onPressed;

  /// Drops the answer. Null draws no cross.
  final VoidCallback? onDropped;

  /// The glyph size for both the chevron and the cross.
  static const double _glyph = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final answered = dropLabel != null && onDropped != null;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: CarinaSpacing.minTouchTarget,
      ),
      child: InputChip(
        // The chevron rides inside the label so it lands after the text; the
        // cross gets InputChip's own trailing delete slot, which is already a
        // separate semantics node.
        label: answered
            ? Text(label)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Flexible, because the rail is 300 points wide and a
                  // German or Finnish question is longer than an English one:
                  // an unconstrained Text takes its natural width and the row
                  // overflows.
                  Flexible(child: Text(label)),
                  const SizedBox(width: CarinaSpacing.xs),
                  Icon(
                    Icons.expand_more,
                    size: _glyph,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
        labelStyle: CarinaTypography.footnote.copyWith(
          color: answered ? colors.primary : colors.secondaryLabel,
        ),
        backgroundColor: answered
            ? colors.primary.withValues(alpha: 0.12)
            : colors.background,
        side: BorderSide(
          color: answered
              ? colors.primary.withValues(alpha: 0.4)
              : colors.separator,
        ),
        showCheckmark: false,
        onPressed: onPressed,
        onDeleted: answered ? onDropped : null,
        deleteIcon: Icon(Icons.close, size: _glyph, color: colors.primary),
        deleteButtonTooltipMessage: dropLabel,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}
