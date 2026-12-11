import 'package:flutter/material.dart';

import 'viewer_bottom_bar.dart';
import 'viewer_navigator.dart';
import 'viewer_slots.dart';
import 'viewer_top_bar.dart';

/// The two viewer bars, faded in and out over the renderer.
///
/// A [Stack] of two [Positioned] bars rather than a [Column] with a [Spacer],
/// because only the bar areas may receive pointer events: the middle passes
/// taps through to the content, where the renderer's own links live.
class ViewerControlsOverlay extends StatelessWidget {
  /// Shows the chrome for [navigator] over the renderer.
  const ViewerControlsOverlay({
    required this.visible,
    required this.title,
    required this.navigator,
    required this.onClose,
    required this.onInteraction,
    super.key,
    this.canAcceptTaps = true,
    this.position,
    this.slots = const ViewerSlots(),
    this.onSettingsTap,
    this.onContentsTap,
    this.settingsActive = false,
  });

  /// Whether the bars are on screen.
  final bool visible;

  /// Whether the bars may take a tap yet — false for the frame that revealed
  /// them, so the touch cannot press what it just uncovered.
  final bool canAcceptTaps;

  /// Name of the item on screen.
  final String title;

  /// The renderer being driven.
  final ViewerNavigator navigator;

  /// Where the renderer is, or null before it has reported.
  final ViewerPosition? position;

  /// The app-supplied surfaces, which decide which affordances exist.
  final ViewerSlots slots;

  /// Invoked by the close affordance.
  final VoidCallback onClose;

  /// Opens the settings sheet. Ignored when no settings slot was filled.
  final VoidCallback? onSettingsTap;

  /// Opens the contents surface. Ignored when neither contents slot was
  /// filled.
  final VoidCallback? onContentsTap;

  /// Called by every control before its own callback.
  final VoidCallback onInteraction;

  /// Whether a settings sheet is open.
  final bool settingsActive;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: _Fade(
          visible: visible,
          canAcceptTaps: canAcceptTaps,
          child: ViewerTopBar(
            title: title,
            sectionLabel: position?.sectionLabel,
            onClose: onClose,
            onInteraction: onInteraction,
            actions: slots.topBarActions?.call(context) ?? const <Widget>[],
            onSettingsTap: slots.settingsSheet == null ? null : onSettingsTap,
            settingsActive: settingsActive,
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        right: 0,
        child: _Fade(
          visible: visible,
          canAcceptTaps: canAcceptTaps,
          child: ViewerBottomBar(
            navigator: navigator,
            position: position,
            onContentsTap: slots.hasContents ? onContentsTap : null,
            onInteraction: onInteraction,
            transportRow: slots.transportRow?.call(context),
          ),
        ),
      ),
    ],
  );
}

class _Fade extends StatelessWidget {
  const _Fade({
    required this.visible,
    required this.canAcceptTaps,
    required this.child,
  });

  final bool visible;
  final bool canAcceptTaps;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !visible || !canAcceptTaps,
    child: AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: child,
    ),
  );
}
