import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design_system/components/bottom_sheet.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// A single entry in the debug sheet.
class CarinaDebugAction {
  /// Creates an entry labelled [label] that opens [panelBuilder] when tapped.
  const CarinaDebugAction({required this.label, required this.panelBuilder});

  /// Row text in the dev-tools sheet.
  final String label;

  /// Builds the panel the row opens, inside a sheet of its own.
  final WidgetBuilder panelBuilder;
}

/// Wraps [child] with a draggable DEV badge that opens [actions] in a sheet.
///
/// Carina does not decide when this is mounted. Mount it under `kDebugMode`
/// so the Dart compiler drops the whole branch from release builds.
class CarinaDebugOverlay extends StatefulWidget {
  /// Puts the badge over [child], listing [actions] when it is tapped.
  const CarinaDebugOverlay({
    required this.child,
    required this.actions,
    super.key,
    this.triggers = const [],
  });

  /// The app this overlay is drawn on top of.
  final Widget child;

  /// Entries the dev-tools sheet lists, in order, above "Hide overlay".
  final List<CarinaDebugAction> actions;

  /// Streams whose every event toggles badge visibility, debounced 500 ms
  /// across all of them.
  ///
  /// Carina supplies none — see `carinaShakeTrigger` for an accelerometer
  /// source, and pass an `EventChannel` stream for the iOS simulator's
  /// "Device > Shake". `Ctrl+\` works with no trigger at all.
  final List<Stream<void>> triggers;

  @override
  State<CarinaDebugOverlay> createState() => _CarinaDebugOverlayState();
}

class _CarinaDebugOverlayState extends State<CarinaDebugOverlay> {
  static const _debounce = Duration(milliseconds: 500);

  final List<StreamSubscription<void>> _triggerSubs = [];

  double _right = 85;
  double _bottom = 66;
  bool _visible = true;
  DateTime _lastTrigger = DateTime(0);

  @override
  void initState() {
    super.initState();
    for (final trigger in widget.triggers) {
      _triggerSubs.add(trigger.listen((_) => _onTrigger(), onError: _ignore));
    }
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
  }

  @override
  void dispose() {
    for (final sub in _triggerSubs) {
      sub.cancel();
    }
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    super.dispose();
  }

  /// A trigger stream that fails is a dead trigger, not a crashed app.
  void _ignore(Object error) {}

  /// Debounced toggle, shared by every trigger source.
  void _onTrigger() {
    final now = DateTime.now();
    if (now.difference(_lastTrigger) >= _debounce) {
      _lastTrigger = now;
      _toggleVisibility();
    }
  }

  bool _onKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backslash &&
        HardwareKeyboard.instance.isControlPressed) {
      _toggleVisibility();
      return true;
    }
    return false;
  }

  void _toggleVisibility() {
    if (mounted) setState(() => _visible = !_visible);
  }

  void _hide() {
    if (mounted) setState(() => _visible = false);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    setState(() {
      _right = (_right - details.delta.dx).clamp(8.0, size.width - 64);
      _bottom = (_bottom - details.delta.dy).clamp(
        padding.bottom + 8,
        size.height - 100,
      );
    });
  }

  void _openAction(CarinaDebugAction action) {
    Navigator.pop(context);
    CarinaBottomSheet.show<void>(
      context: context,
      builder: (scrollController) => CarinaBottomSheet(
        title: action.label,
        content: ListView(
          controller: scrollController,
          children: [Builder(builder: action.panelBuilder)],
        ),
      ),
    );
  }

  void _openPanel() {
    CarinaBottomSheet.show<void>(
      context: context,
      builder: (scrollController) => CarinaBottomSheet(
        title: 'Dev Tools',
        content: ListView(
          controller: scrollController,
          children: [
            ...widget.actions.map(
              (action) => ListTile(
                title: Text(action.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openAction(action),
              ),
            ),
            const Divider(),
            ListTile(
              title: const Text('Hide overlay'),
              leading: const Icon(Icons.visibility_off_outlined),
              onTap: () {
                Navigator.pop(context);
                _hide();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (_visible)
        Positioned(
          right: _right,
          bottom: _bottom,
          child: GestureDetector(
            onTap: _openPanel,
            onLongPress: _hide,
            onPanUpdate: _onPanUpdate,
            child: const _DevBadge(),
          ),
        ),
    ],
  );
}

class _DevBadge extends StatelessWidget {
  const _DevBadge();

  @override
  Widget build(BuildContext context) => Material(
    color: context.carinaColors.primary,
    borderRadius: CarinaRadii.smAll,
    elevation: 4,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CarinaSpacing.sm,
        vertical: CarinaSpacing.xs,
      ),
      child: Text(
        'DEV',
        style: CarinaTypography.caption1.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    ),
  );
}
