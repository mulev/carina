import 'dart:async';

import 'package:flutter/widgets.dart';

/// Owns whether the viewer chrome is on screen, and when it goes away.
///
/// A port of fablum's reader overlay controller: a 5-second auto-hide, a
/// 300 ms repeat-tap suppressor, a one-frame tap block after the bars appear,
/// and one private setter behind every visibility change.
class ViewerChromeController {
  /// Drives the chrome, calling [onStateChanged] whenever the screen must
  /// rebuild.
  ViewerChromeController({
    required this.onStateChanged,
    this.autoHideAfter = const Duration(seconds: 5),
  });

  /// Called whenever visibility or tap acceptance moved.
  final VoidCallback onStateChanged;

  /// How long the bars stay up after the last interaction.
  final Duration autoHideAfter;

  /// Whether the chrome is on screen, published for collaborators that must
  /// react without the viewer rebuilding them.
  ///
  /// Written only by `_setVisible`, the single place visibility moves, so the
  /// notifier cannot drift from the flag it mirrors.
  final ValueNotifier<bool> chromeVisible = ValueNotifier(false);

  static const _repeatTapWindow = Duration(milliseconds: 300);

  final Set<Object> _holds = <Object>{};
  bool _visible = false;
  bool _canAcceptTaps = true;
  Timer? _autoHideTimer;
  DateTime? _lastTapTime;

  /// Whether the chrome is currently on screen.
  bool get isVisible => _visible;

  /// False for exactly one frame after the bars appear, so the touch that
  /// revealed them cannot also press what they revealed.
  bool get canAcceptTaps => _canAcceptTaps;

  /// Whether anything is holding the bars up.
  ///
  /// Derived, never assigned. Two collaborators holding for unrelated reasons
  /// must not be able to release each other: fablum carried one assignable
  /// flag with two writers, and a read-aloud availability check finishing
  /// while a tip note stood released the note's hold and hid the bars under
  /// the card.
  bool get autoHideSuppressed => _holds.isNotEmpty;

  /// Keeps the bars up until [removeHold] is called with the same [token].
  ///
  /// Use a distinct token per reason — `#transport`, `#guidanceNote`.
  void addHold(Object token) {
    _holds.add(token);
    _autoHideTimer?.cancel();
  }

  /// Releases the hold [token] took.
  void removeHold(Object token) {
    _holds.remove(token);
    resetAutoHideTimer();
  }

  /// Toggles for a tap the scaffold has already attributed to the renderer.
  ///
  /// Position is the scaffold's business: it re-runs Flutter's hit test and
  /// calls this only when the page owns the point.
  ///
  /// The window is a suppressor, not a detector: one physical touch reported
  /// twice — a habitual double tap, a renderer's own double-tap-to-zoom —
  /// would otherwise toggle twice and flicker. The first tap wins.
  void handleTap() {
    final now = DateTime.now();
    final last = _lastTapTime;
    if (last != null && now.difference(last) < _repeatTapWindow) return;

    _lastTapTime = now;
    toggle();
  }

  /// Flips the chrome between shown and hidden.
  void toggle() {
    _setVisible(!_visible);

    if (_visible) {
      _canAcceptTaps = false;
      // Re-enable tap acceptance after the current frame completes. Always a
      // hide→show flip in here: the flag was just inverted, so `_visible`
      // being true is the same fact as "was hidden a statement ago".
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _canAcceptTaps = true;
        onStateChanged();
      });
      startAutoHideTimer();
    } else {
      _autoHideTimer?.cancel();
    }

    onStateChanged();
  }

  /// Brings the chrome up, or does nothing when it is already up.
  void show() {
    if (_visible) return;
    toggle();
  }

  /// Puts the chrome away, or does nothing when it is already away.
  void hide() {
    if (!_visible) return;
    toggle();
  }

  /// Starts the countdown that puts the bars away, unless something holds
  /// them up.
  void startAutoHideTimer() {
    _autoHideTimer?.cancel();
    if (autoHideSuppressed) return;
    _autoHideTimer = Timer(autoHideAfter, () {
      if (_visible && !autoHideSuppressed) {
        _setVisible(false);
        onStateChanged();
      }
    });
  }

  /// Restarts the countdown, which an interaction with the chrome does.
  void resetAutoHideTimer() {
    if (_visible) startAutoHideTimer();
  }

  /// Cancels the countdown and disposes [chromeVisible].
  void dispose() {
    _autoHideTimer?.cancel();
    chromeVisible.dispose();
  }

  /// The one place visibility moves, so [chromeVisible] cannot fall behind
  /// it. Deliberately silent: the call sites own [onStateChanged].
  void _setVisible(bool visible) {
    _visible = visible;
    chromeVisible.value = visible;
  }
}
