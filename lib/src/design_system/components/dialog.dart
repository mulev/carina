import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// Layout mode for dialog action buttons.
enum CarinaDialogActionsLayout {
  /// Actions arranged side-by-side (default for confirmations).
  horizontal,

  /// Actions stacked vertically (for destructive dialogs).
  stacked,
}

/// Apple HIG-styled dialog component.
///
/// Provides consistent styling with 16px border radius, 20px padding,
/// and proper action button layout.
class CarinaDialog extends StatelessWidget {
  /// Creates a modal alert with [title], [content] and an optional action row.
  const CarinaDialog({
    required this.title,
    required this.content,
    super.key,
    this.actions = const [],
    this.actionsLayout = CarinaDialogActionsLayout.horizontal,
  });

  /// Heading of the dialog. Already localized.
  final String title;

  /// Body of the dialog, below the title.
  final Widget content;

  /// Action widgets laid out according to [actionsLayout]. Empty renders no
  /// action area.
  final List<Widget> actions;

  /// How [actions] are arranged.
  final CarinaDialogActionsLayout actionsLayout;

  /// Shows a dialog with consistent Apple-style appearance.
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget content,
    List<Widget> actions = const [],
    CarinaDialogActionsLayout actionsLayout =
        CarinaDialogActionsLayout.horizontal,
    bool barrierDismissible = true,
  }) => showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (context) => CarinaDialog(
      title: title,
      content: content,
      actions: actions,
      actionsLayout: actionsLayout,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: CarinaRadii.xlAll,
        side: BorderSide(color: colors.separator, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(CarinaSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: CarinaTypography.headline,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: CarinaSpacing.lg),
            content,
            if (actions.isNotEmpty) ...[
              const SizedBox(height: CarinaSpacing.xl),
              _buildActions(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    if (actionsLayout == CarinaDialogActionsLayout.stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: actions
            .map(
              (action) => Padding(
                padding: const EdgeInsets.only(top: CarinaSpacing.sm),
                child: action,
              ),
            )
            .toList(),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: actions
          .map(
            (action) => Padding(
              padding: const EdgeInsets.only(left: CarinaSpacing.sm),
              child: action,
            ),
          )
          .toList(),
    );
  }
}
