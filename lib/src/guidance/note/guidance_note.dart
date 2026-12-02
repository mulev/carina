import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design_system/components/anchored_menu_layout.dart';
import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../design_system/theme/shadows.dart';
import '../../design_system/theme/spacing.dart';
import '../../design_system/theme/typography.dart';
import '../../l10n/carina_l10n_context.dart';
import 'note_placement.dart';

/// Size of the caret that points a card at its target.
const double _caretWidth = 16;
const double _caretHeight = 8;

/// The widest a card may grow, however much room the screen offers.
const double _maxCardWidth = 280;

/// One lesson anchored to [target], as an opaque card with a caret.
///
/// One form, deliberately. The gutter form fablum's donor used to choose
/// between drew 13pt italic type straight over cover artwork — measured at
/// 1.00:1 on a dark cover — and on a phone it was the only form a 44pt control
/// could get, because the widest gutter beside one is at worst
/// (393 − 44) / 2 = 174.5pt against the 140pt the layout probe asked for.
///
/// Place it in an [Overlay] entry or as a child of a [Stack]. It fills the
/// space it is given but paints only the card, so taps anywhere else reach the
/// screen underneath — a note explains, it never takes over.
///
/// [target] and [obstructions] are read in the coordinates of the box this
/// note fills, which is the whole window only when its host owns the window.
/// `GuidanceHost` resolves both against its own box before handing them over.
/// [obstructions] is the space the note may not enter: a caller passes only
/// what it can see and this widget cannot — the system insets, reduced to the
/// part of the box they actually reach. It never adds docked content's
/// height, because content the host's box already sits above is reserved by
/// the box itself, and adding it here would reserve it twice.
class GuidanceNote extends StatelessWidget {
  /// A note over [target] saying [message].
  const GuidanceNote({
    required this.target,
    required this.message,
    required this.onDismiss,
    super.key,
    this.paintedKey,
    this.obstructions = EdgeInsets.zero,
  });

  /// The card itself, for a test that measures where it landed.
  static const cardKey = ValueKey('guidance_note_card');

  /// The caret that points the card at its target.
  static const caretKey = ValueKey('guidance_note_caret');

  /// The dismiss action, for `tester.tap`.
  static const dismissKey = ValueKey('guidance_note_dismiss');

  /// The fade wrapper, absent entirely when the reader asked for less motion.
  static const fadeKey = ValueKey('guidance_note_fade');

  /// Rect of the thing being explained, in the coordinates of the box this
  /// note fills.
  final Rect target;

  /// The lesson's sentence, already resolved from the app's own strings.
  final String message;

  /// Space the note may not render into.
  final EdgeInsets obstructions;

  /// The host's handle on the card, used to prove the note reached a frame.
  /// Null outside a host — the note is a widget anyone may pump.
  final GlobalKey? paintedKey;

  /// Called when the card's dismiss action is tapped.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // The box this note fills, never `MediaQuery.sizeOf`: the card is laid
    // out in that box, and a host inside a sheet or a pane hands over a
    // target and obstructions measured against it, so reading the window
    // here would place a card in one frame of reference using another's.
    builder: (context, constraints) => SizedBox.expand(
      child: _fade(context, _card(context, constraints.biggest)),
    ),
  );

  /// Fades the note in, unless the reader asked the system for less motion —
  /// in which case it is simply there, at full opacity, on the first frame.
  Widget _fade(BuildContext context, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (context, value, child) =>
          Opacity(key: fadeKey, opacity: value, child: child),
      child: child,
    );
  }

  /// The card: an opaque note anchored to the target's nearest free edge,
  /// which reflows above the obstructions rather than hiding behind them.
  Widget _card(BuildContext context, Size bounds) {
    final colors = context.carinaColors;
    final leftLimit = obstructions.left;
    final rightLimit = bounds.width - obstructions.right;
    final roomBelow = bounds.height - obstructions.bottom - target.bottom;
    final roomAbove = target.top - obstructions.top;
    final preferBelow = roomBelow >= roomAbove;

    // The card takes a known width so the caret can be placed against the
    // target after the card itself has been pushed off centre by an edge.
    final cardWidth = math.max(
      0.0,
      math.min(_maxCardWidth, rightLimit - leftLimit - CarinaSpacing.lg * 2),
    );
    final cardLeft = clampToBounds(
      target.center.dx - cardWidth / 2,
      leftLimit,
      rightLimit - cardWidth,
    );
    // Kept a corner's width inside the card, so a target at the screen edge
    // still gets a caret that reads as attached to it.
    final caretCentre = clampToBounds(
      target.center.dx - cardLeft,
      CarinaRadii.md + _caretWidth / 2,
      cardWidth - CarinaRadii.md - _caretWidth / 2,
    );

    final caret = Padding(
      padding: EdgeInsets.only(left: caretCentre - _caretWidth / 2),
      child: CustomPaint(
        key: caretKey,
        size: const Size(_caretWidth, _caretHeight),
        painter: _CaretPainter(
          color: colors.tertiaryBackground,
          pointsUp: preferBelow,
        ),
      ),
    );

    final box = KeyedSubtree(
      key: paintedKey,
      child: Container(
        key: cardKey,
        padding: const EdgeInsets.fromLTRB(
          CarinaSpacing.lg,
          CarinaSpacing.md,
          CarinaSpacing.lg,
          CarinaSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.tertiaryBackground,
          borderRadius: CarinaRadii.mdAll,
          boxShadow: context.carinaShadows.elevated,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _liveMessage(
              CarinaTypography.footnote.copyWith(color: colors.label),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _dismissAction(context, colors),
            ),
          ],
        ),
      ),
    );

    return CustomSingleChildLayout(
      delegate: NotePlacement(
        obstructions: obstructions,
        maxChildWidth: cardWidth,
        left: cardLeft,
        anchorY: preferBelow ? target.bottom : target.top,
        anchor: preferBelow ? NoteAnchor.below : NoteAnchor.above,
      ),
      child: SizedBox(
        width: cardWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: preferBelow ? [caret, box] : [box, caret],
        ),
      ),
    );
  }

  /// The copy, announced on appear and published as one node so a reader hears
  /// the sentence rather than its fragments.
  Widget _liveMessage(TextStyle style) => Semantics(
    container: true,
    liveRegion: true,
    label: message,
    child: ExcludeSemantics(child: Text(message, style: style)),
  );

  Widget _dismissAction(BuildContext context, CarinaColorScheme colors) =>
      Semantics(
        button: true,
        child: GestureDetector(
          key: dismissKey,
          behavior: HitTestBehavior.opaque,
          onTap: onDismiss,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: CarinaSpacing.minTouchTarget,
              minWidth: CarinaSpacing.minTouchTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: CarinaSpacing.sm,
                ),
                child: Text(
                  context.carinaL10n.commonGotIt,
                  style: CarinaTypography.subheadline.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The card's caret, pointing at the target's nearest edge.
class _CaretPainter extends CustomPainter {
  const _CaretPainter({required this.color, required this.pointsUp});

  final Color color;
  final bool pointsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (pointsUp) {
      path
        ..moveTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height);
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CaretPainter old) =>
      color != old.color || pointsUp != old.pointsUp;
}
