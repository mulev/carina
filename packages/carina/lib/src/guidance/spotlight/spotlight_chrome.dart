import 'package:flutter/material.dart';

import '../../design_system/theme/spacing.dart';
import '../../l10n/carina_l10n_context.dart';

/// Renders a spotlight's navigation affordances: back, forward, and leave.
///
/// komiro's three controls were a bare [GestureDetector] around an [Icon] and
/// a bare [Text] — nothing a screen reader could name. Each one here is a
/// named button of at least one touch target, which is why this is its own
/// file rather than three builders inside the spotlight.
class SpotlightChrome extends StatelessWidget {
  /// The three controls, drawn over the backdrop.
  const SpotlightChrome({
    required this.skipLabel,
    required this.skipStyle,
    required this.onSkip,
    required this.onForward,
    required this.onBack,
    required this.showBack,
    required this.arrowVerticalFraction,
    required this.skipTopOffset,
    super.key,
  });

  /// The word for leaving the sequence.
  final String skipLabel;

  /// The face [skipLabel] is drawn in — the step's own annotation style.
  final TextStyle skipStyle;

  /// Leaves the sequence without finishing it.
  final VoidCallback onSkip;

  /// Moves to the next step, or finishes on the last one.
  final VoidCallback onForward;

  /// Returns to the previous step.
  final VoidCallback onBack;

  /// Whether going back means anything here. When false the affordance keeps
  /// its place in the layout but is invisible, inert and unannounced.
  final bool showBack;

  /// Where the two arrows sit, as a fraction of screen height.
  final double arrowVerticalFraction;

  /// Top edge of the skip control, or null to sit under the status bar.
  final double? skipTopOffset;

  @override
  Widget build(BuildContext context) {
    final arrowTop = MediaQuery.sizeOf(context).height * arrowVerticalFraction;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: CarinaSpacing.sm,
          top: arrowTop,
          child: Opacity(
            opacity: showBack ? 1.0 : 0.0,
            child: IgnorePointer(
              ignoring: !showBack,
              child: ExcludeSemantics(
                excluding: !showBack,
                child: _ArrowButton(
                  icon: Icons.chevron_left,
                  label: context.carinaL10n.guidancePreviousStep,
                  onTap: onBack,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: CarinaSpacing.sm,
          top: arrowTop,
          child: _ArrowButton(
            icon: Icons.chevron_right,
            label: context.carinaL10n.guidanceNextStep,
            onTap: onForward,
          ),
        ),
        Positioned(
          top: skipTopOffset ?? MediaQuery.paddingOf(context).top,
          left: CarinaSpacing.lg,
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSkip,
              child: SizedBox(
                height: kToolbarHeight,
                child: Center(
                  widthFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: CarinaSpacing.minTouchTarget,
                    ),
                    child: Text(
                      skipLabel,
                      style: skipStyle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One arrow control: an icon a reader can name, in a box a finger can hit.
class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: CarinaSpacing.minTouchTarget,
        height: CarinaSpacing.minTouchTarget,
        child: Icon(icon, color: Colors.white, size: 32),
      ),
    ),
  );
}
