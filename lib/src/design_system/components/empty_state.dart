import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// One tappable row in a [CarinaEmptyState]'s action list.
///
/// A null [onTap] renders the row dimmed and inert — for an action that needs
/// a connection while the device is offline.
class CarinaEmptyStateAction {
  /// Creates one action row.
  const CarinaEmptyStateAction({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.onTap,
  });

  /// Leading glyph.
  final IconData icon;

  /// First line, already localized.
  final String label;

  /// Second line, already localized.
  final String subtitle;

  /// Called on tap. Null dims the row and makes it inert.
  final VoidCallback? onTap;
}

/// Fills a screen that has nothing to show with a titled block of offered
/// actions.
///
/// The block hangs off the leading gutter and sits a little above the centre
/// of the safe content area, with an optional icon, description, action rows
/// and action button. It stops growing at a readable width and centres itself
/// in anything wider, so a tablet-sized window does not stretch a row of 44pt
/// across it.
class CarinaEmptyState extends StatelessWidget {
  /// Creates an empty state headed by [title].
  const CarinaEmptyState({
    required this.title,
    super.key,
    this.icon,
    this.description,
    this.actions = const [],
    this.actionLabel,
    this.onAction,
    this.announceTitle = false,
  });

  /// Primary line, already localized.
  final String title;

  /// Glyph above the title.
  final IconData? icon;

  /// Secondary line under the title.
  final String? description;

  /// Tappable rows rendered beneath the description.
  final List<CarinaEmptyStateAction> actions;

  /// Label of the trailing text button. Requires [onAction].
  final String? actionLabel;

  /// Callback of the trailing text button. Requires [actionLabel].
  final VoidCallback? onAction;

  /// Whether [title] is announced the moment this state arrives.
  ///
  /// For a state that replaces content without a tap — a request that failed
  /// — where a screen reader would otherwise say nothing at all.
  final bool announceTitle;

  /// Where the block sits in the space the safe area leaves it.
  ///
  /// A geometric centre reads low here: the grey action card carries the
  /// block's visual mass and a FAB hangs in the bottom corner. `-0.12` keeps
  /// 44% of the free space above the block instead of half.
  static const Alignment _blockAlignment = Alignment(0, -0.12);

  /// Ems of body text the block's box may span before it stops growing.
  ///
  /// A readable width is defined against the active text size rather than as
  /// a point constant, so the cap scales with the `TextScaler`: 35 ems is
  /// ~595pt at 17pt body text. Rationale is in
  /// `docs/03-design-system/components.md`.
  static const double _readableEms = 35;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return SafeArea(
      child: LayoutBuilder(
        // Scrollable so the action rows stay reachable at accessibility text
        // sizes: on an empty screen they may be the only way forward.
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            // The block is centred in the viewport when it fits and scrolls
            // from the top when it does not. A parent that hands down no
            // height at all (a list, a shrink-wrapping column) has nothing to
            // centre in, so the block just takes its own height there.
            constraints: BoxConstraints(
              minHeight: constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : 0,
            ),
            child: Align(
              alignment: _blockAlignment,
              child: ConstrainedBox(
                // Intersected with the incoming constraints, so a narrower
                // viewport needs no clamp.
                constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.textScalerOf(
                        context,
                      ).scale(CarinaTypography.body.fontSize!) *
                      _readableEms,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CarinaSpacing.xxl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    // The action card fills the block's width, so stretching
                    // every child gives the title and description the same
                    // box to start in.
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (icon != null) _icon(colors),
                      _title(),
                      if (description != null) _description(colors),
                      if (actions.isNotEmpty) _actions(colors),
                      if (actionLabel != null && onAction != null)
                        _actionButton(colors),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _icon(CarinaColorScheme colors) => Padding(
    padding: const EdgeInsets.only(bottom: CarinaSpacing.lg),
    // Align beats the stretch: without it the icon's box fills the width and
    // the glyph centres itself inside it.
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Icon(icon, size: 48, color: colors.tertiaryLabel),
    ),
  );

  Widget _title() {
    final text = Text(
      title,
      style: CarinaTypography.title2,
      textAlign: TextAlign.start,
    );
    // The annotation merges into the text's own node, so the sentence is both
    // what is read and what is announced — one node, not two.
    return announceTitle ? Semantics(liveRegion: true, child: text) : text;
  }

  Widget _description(CarinaColorScheme colors) => Padding(
    // Tight to the title: the two lines are one thought, and 16pt under a
    // leading-aligned title reads as two unrelated lines.
    padding: const EdgeInsets.only(top: CarinaSpacing.xs),
    child: Text(
      description!,
      style: CarinaTypography.body.copyWith(color: colors.secondaryLabel),
      textAlign: TextAlign.start,
    ),
  );

  Widget _actions(CarinaColorScheme colors) => Padding(
    padding: const EdgeInsets.only(top: CarinaSpacing.xl),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryBackground,
        borderRadius: CarinaRadii.mdAll,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, action) in actions.indexed) ...[
            if (index > 0)
              Divider(height: 1, thickness: 1, color: colors.separator),
            _actionRow(colors, action, _rowRadius(index)),
          ],
        ],
      ),
    ),
  );

  /// Corners the row at [index] shares with the group's rounded container.
  ///
  /// A row's splash and pressed highlight are clipped to the row's own box, so
  /// rounding a corner that sits on an interior seam pulls the fill away from
  /// the divider and leaves the container's background showing through.
  BorderRadius _rowRadius(int index) {
    if (actions.length == 1) return CarinaRadii.mdAll;
    if (index == 0) return CarinaRadii.mdTop;
    if (index == actions.length - 1) return CarinaRadii.mdBottom;
    return BorderRadius.zero;
  }

  Widget _actionRow(
    CarinaColorScheme colors,
    CarinaEmptyStateAction action,
    BorderRadius radius,
  ) {
    final enabled = action.onTap != null;
    // One node per row: label and subtitle reach a screen reader as one
    // button, and a row with no callback announces as disabled instead of
    // relying on the dim alone.
    return Semantics(
      label: '${action.label}. ${action.subtitle}',
      button: true,
      enabled: enabled,
      // ExcludeSemantics sits under the InkWell, not over it: the label above
      // replaces the two raw text leaves while the row keeps its tap action.
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: action.onTap,
          borderRadius: radius,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: CarinaSpacing.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: CarinaSpacing.lg,
                  vertical: CarinaSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      action.icon,
                      size: 22,
                      color: enabled ? colors.primary : colors.tertiaryLabel,
                    ),
                    const SizedBox(width: CarinaSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            action.label,
                            style: CarinaTypography.body.copyWith(
                              color: enabled
                                  ? colors.label
                                  : colors.tertiaryLabel,
                            ),
                          ),
                          const SizedBox(height: CarinaSpacing.xs),
                          Text(
                            action.subtitle,
                            style: CarinaTypography.footnote.copyWith(
                              color: enabled
                                  ? colors.secondaryLabel
                                  : colors.tertiaryLabel,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionButton(CarinaColorScheme colors) => Padding(
    padding: const EdgeInsets.only(top: CarinaSpacing.xl),
    // Align beats the stretch: a button that fills the width reads as a bar.
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        onPressed: onAction,
        child: Text(
          actionLabel!,
          style: CarinaTypography.body.copyWith(color: colors.primary),
        ),
      ),
    ),
  );
}
