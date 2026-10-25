import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/shadows.dart';
import 'fab_action_row.dart';

/// One action offered by an expanded [CarinaFab].
class CarinaFabAction {
  /// Creates an action. A null [onPressed] renders the row dimmed and inert.
  const CarinaFabAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isWarning = false,
  });

  /// Creates a non-interactive warning row — offline mode, say.
  const CarinaFabAction.warning({
    required this.label,
    this.icon = Icons.warning_amber,
  }) : onPressed = null,
       isWarning = true;

  /// Glyph on the mini button.
  final IconData icon;

  /// Pill text, already localized.
  final String label;

  /// Called on tap. Null dims the row and makes it inert.
  final VoidCallback? onPressed;

  /// Whether the row renders in the warning colour and refuses taps.
  final bool isWarning;
}

/// Floating action button, optionally expanding into a column of actions.
///
/// The expanded form is a [TapRegion] with `consumeOutsideTaps` while open, so
/// a tap outside closes it without reaching what is underneath.
///
/// The button does not lift itself off a toast: that stays the screen's job,
/// which wraps it in the same `AnimatedPadding` on
/// `CarinaToastController.instance` that `CarinaToastBody` applies to the
/// body. See `docs/03-design-system/bottom-edge-contract.md`.
class CarinaFab extends StatefulWidget {
  /// Creates a button that needs either [onPressed] or [actions].
  const CarinaFab({
    super.key,
    this.onPressed,
    this.icon = Icons.add,
    this.actions,
    this.semanticLabel,
  }) : assert(
         onPressed != null || actions != null,
         'Either onPressed or actions must be provided',
       );

  /// Creates a single-action button.
  const CarinaFab.simple({
    required VoidCallback this.onPressed,
    super.key,
    this.icon = Icons.add,
    this.semanticLabel,
  }) : actions = null;

  /// Creates a button that expands into [actions].
  const CarinaFab.expandable({
    required List<CarinaFabAction> this.actions,
    super.key,
    this.semanticLabel,
  }) : onPressed = null,
       icon = Icons.add;

  /// Called on tap when the button carries no [actions].
  final VoidCallback? onPressed;

  /// Glyph on the main button.
  final IconData icon;

  /// Rows the button expands into. Non-null makes the button expandable.
  final List<CarinaFabAction>? actions;

  /// Accessibility label for the main button. The caller's to supply — carina
  /// ships no wording of its own.
  final String? semanticLabel;

  /// Vertical pitch between two expanded action rows.
  static const double _actionSpacing = 56;

  /// Gap between the main button and the first action row.
  static const double _firstActionGap = 12;

  /// Diameter of the main button.
  static const double _diameter = 56;

  @override
  State<CarinaFab> createState() => _CarinaFabState();
}

class _CarinaFabState extends State<CarinaFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _expand;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    // Eagerly, not lazily: a simple FAB never animates, and a `late` field
    // first touched from `dispose` builds its ticker against a deactivated
    // element.
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _expand = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  bool get _isExpandable =>
      widget.actions != null && widget.actions!.isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _isOpen = !_isOpen;
      if (_isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  void _close() {
    if (!_isOpen) return;
    setState(() {
      _isOpen = false;
      _controller.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isExpandable) return _mainButton(context);

    final actions = widget.actions!;
    return TapRegion(
      onTapOutside: _isOpen ? (_) => _close() : null,
      consumeOutsideTaps: _isOpen,
      child: SizedBox(
        width: 220,
        height:
            CarinaFab._diameter +
            CarinaFab._firstActionGap +
            actions.length * CarinaFab._actionSpacing,
        child: Stack(
          alignment: Alignment.bottomRight,
          clipBehavior: Clip.none,
          children: [
            for (final (index, action) in actions.indexed)
              _actionRow(action, index),
            Positioned(bottom: 0, right: 0, child: _mainButton(context)),
          ],
        ),
      ),
    );
  }

  Widget _actionRow(CarinaFabAction action, int index) {
    final offset =
        CarinaFab._diameter +
        CarinaFab._firstActionGap +
        index * CarinaFab._actionSpacing;
    return AnimatedBuilder(
      animation: _expand,
      builder: (context, child) => Positioned(
        bottom: offset * _expand.value,
        right: 0,
        child: IgnorePointer(
          ignoring: _expand.value < 0.5,
          child: Opacity(
            opacity: _expand.value,
            child: Transform.scale(
              scale: 0.8 + 0.2 * _expand.value,
              child: child,
            ),
          ),
        ),
      ),
      child: CarinaFabActionRow(action: action, onClose: _close),
    );
  }

  Widget _mainButton(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: context.shadows.elevated,
      ),
      child: Semantics(
        button: true,
        enabled: true,
        label: widget.semanticLabel,
        toggled: _isExpandable ? _isOpen : null,
        child: Material(
          color: colors.primary,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: _isExpandable ? _toggle : widget.onPressed,
            customBorder: const CircleBorder(),
            splashColor: Colors.white.withValues(alpha: 0.2),
            highlightColor: Colors.white.withValues(alpha: 0.1),
            child: SizedBox(
              width: CarinaFab._diameter,
              height: CarinaFab._diameter,
              child: AnimatedRotation(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                turns: _isOpen ? 0.125 : 0, // 45 degrees
                child: ExcludeSemantics(
                  child: Icon(widget.icon, color: Colors.white, size: 24),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
