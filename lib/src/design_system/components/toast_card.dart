import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'toast_offsets.dart';

/// One toast, rendered as an animated card above the reserved bottom edge.
///
/// `CarinaToast` builds this into an `OverlayEntry`; it is public so it can
/// carry its own widget test, pumped inside a bare [Stack] with no overlay.
class CarinaToastCard extends StatefulWidget {
  /// Creates the card for one toast.
  const CarinaToastCard({
    required this.message,
    required this.isError,
    required this.duration,
    required this.bottomInset,
    required this.onDismiss,
    super.key,
    this.onTap,
    this.action,
  });

  /// The key on the trailing action label, for tests and golden selectors.
  static const actionKey = Key('carina_toast_action');

  /// The already-localized message.
  final String message;

  /// Renders [message] in the destructive colour.
  final bool isError;

  /// How long the card stays before it dismisses itself.
  final Duration duration;

  /// The system inset at the window's bottom edge, in logical pixels.
  final double bottomInset;

  /// Removes the card's overlay entry.
  final VoidCallback onDismiss;

  /// Makes the whole message a tappable link. Mutually exclusive with
  /// [action].
  final VoidCallback? onTap;

  /// A separate tappable label after the message.
  final SnackBarAction? action;

  @override
  State<CarinaToastCard> createState() => _CarinaToastCardState();
}

class _CarinaToastCardState extends State<CarinaToastCard>
    with SingleTickerProviderStateMixin {
  /// Either source moves the card: the stack when a sibling toast comes or
  /// goes, the dock when app content appears or disappears beneath it. Built
  /// once — [Listenable.merge] allocates a new object per call, and
  /// [ListenableBuilder] re-subscribes whenever that identity changes.
  final _reposition = Listenable.merge([
    CarinaToastStack.instance,
    CarinaBottomDock.instance,
  ]);
  final _measureKey = GlobalKey();

  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  late final int _stackId;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _stackId = CarinaToastStack.instance.register();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 220),
      vsync: this,
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
    _dismissTimer = Timer(widget.duration, _dismiss);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _measureKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) return;
      CarinaToastStack.instance.updateHeight(_stackId, box.size.height);
    });
  }

  @override
  void dispose() {
    CarinaToastStack.instance.remove(_stackId);
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() {
    CarinaToastStack.instance.remove(_stackId);
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return ListenableBuilder(
      listenable: _reposition,
      builder: (context, _) => Positioned(
        // `max`, not `+`: a docked bar's published height is measured from the
        // window's bottom edge and already spans the system inset the bar
        // paints through, so adding them counts that inset twice and leaves a
        // nav-bar-sized gap between the toast and the bar it is clearing.
        bottom: CarinaToastStack.instance.bottomOffsetFor(
          _stackId,
          math.max(widget.bottomInset, CarinaBottomDock.instance.value),
        ),
        left: CarinaSpacing.lg,
        right: CarinaSpacing.lg,
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(opacity: _opacity, child: _card(colors)),
        ),
      ),
    );
  }

  Widget _card(CarinaColorScheme colors) => Material(
    key: _measureKey,
    color: colors.secondaryBackground,
    shape: RoundedRectangleBorder(
      borderRadius: CarinaRadii.lgAll,
      side: BorderSide(color: colors.separator, width: 0.5),
    ),
    elevation: 8,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CarinaSpacing.lg,
        vertical: CarinaSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(child: _message(colors)),
          if (widget.action != null) ...[
            const SizedBox(width: CarinaSpacing.sm),
            _actionLabel(colors, widget.action!),
          ],
        ],
      ),
    ),
  );

  Widget _message(CarinaColorScheme colors) {
    if (widget.onTap == null) {
      return Text(
        widget.message,
        textAlign: TextAlign.center,
        style: CarinaTypography.callout.copyWith(
          color: widget.isError ? colors.destructive : colors.label,
        ),
      );
    }
    return GestureDetector(
      onTap: () {
        _dismiss();
        widget.onTap!();
      },
      child: Text(
        widget.message,
        textAlign: TextAlign.center,
        style: CarinaTypography.callout.copyWith(
          color: colors.primary,
          decoration: TextDecoration.underline,
          decorationColor: colors.primary,
        ),
      ),
    );
  }

  Widget _actionLabel(CarinaColorScheme colors, SnackBarAction action) =>
      GestureDetector(
        key: CarinaToastCard.actionKey,
        onTap: () {
          _dismiss();
          action.onPressed();
        },
        child: Text(
          action.label,
          style: CarinaTypography.callout.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}
