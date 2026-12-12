import 'package:flutter/material.dart';

import '../design_system/components/icon_button.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';

/// The viewer's top bar: the title, the way out, and the app's own actions.
class ViewerTopBar extends StatelessWidget {
  /// Titles the bar and wires its two fixed affordances.
  const ViewerTopBar({
    required this.title,
    required this.onClose,
    required this.onInteraction,
    super.key,
    this.sectionLabel,
    this.actions = const <Widget>[],
    this.onSettingsTap,
    this.settingsActive = false,
  });

  /// Name of the item on screen, already localized by the app.
  final String title;

  /// The section the position falls in, rendered under [title]. Null renders
  /// nothing — the row keeps its height from the title alone.
  final String? sectionLabel;

  /// Invoked by the close affordance.
  final VoidCallback onClose;

  /// Called before every other callback here, so pressing a control resets
  /// the auto-hide rather than racing it.
  final VoidCallback onInteraction;

  /// The app's own affordances, between the title and the settings button.
  final List<Widget> actions;

  /// Opens the settings sheet. Null removes the button.
  final VoidCallback? onSettingsTap;

  /// Whether a settings sheet is open, which tints the button.
  final bool settingsActive;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final settingsTap = onSettingsTap;

    // Opaque on purpose, unlike the bottom bar: this background claims every
    // point inside the bar. The fall-through below was bought by RD-14, RD-22
    // and RD-37, all filed against the bottom bar's readout and its disabled
    // chevrons, and it costs a hidden chrome on every miss. The title block
    // bought none of it. See docs/02-architecture/viewer.md.
    return ColoredBox(
      color: colors.secondaryBackground.withValues(alpha: 0.95),
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + CarinaSpacing.sm,
          left: CarinaSpacing.sm,
          right: CarinaSpacing.sm,
          bottom: CarinaSpacing.xl,
        ),
        child: Row(
          children: [
            CarinaIconButton(
              icon: Icons.close,
              onPressed: () {
                onInteraction();
                onClose();
              },
              color: colors.label,
              tooltip: context.carinaL10n.viewerCloseTooltip,
            ),
            const SizedBox(width: CarinaSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: CarinaTypography.headline.copyWith(
                      color: colors.label,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (sectionLabel != null)
                    Text(
                      sectionLabel!,
                      style: CarinaTypography.subheadline.copyWith(
                        color: colors.secondaryLabel,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            for (final action in actions) ...[
              const SizedBox(width: CarinaSpacing.sm),
              action,
            ],
            if (settingsTap != null) ...[
              const SizedBox(width: CarinaSpacing.sm),
              CarinaIconButton(
                icon: Icons.tune,
                onPressed: () {
                  onInteraction();
                  settingsTap();
                },
                color: settingsActive ? colors.primary : colors.label,
                tooltip: context.carinaL10n.viewerSettingsTooltip,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
