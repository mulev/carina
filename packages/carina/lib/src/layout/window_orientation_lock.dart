import 'dart:ui' show FlutterView;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'carina_breakpoints.dart';

const List<DeviceOrientation> _compact = [DeviceOrientation.portraitUp];
const List<DeviceOrientation> _free = [
  DeviceOrientation.portraitUp,
  DeviceOrientation.portraitDown,
  DeviceOrientation.landscapeLeft,
  DeviceOrientation.landscapeRight,
];

/// What the policy would allow for a window of [size] — the decision on its
/// own, callable without installing anything.
List<DeviceOrientation> allowedOrientationsFor(
  Size size, {
  CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
}) => breakpoints.isTablet(size) ? _free : _compact;

/// Re-applies the platform orientation lock whenever the window changes size.
///
/// An observer, not a one-shot: reading the window once before `runApp` left a
/// foldable that launched folded portrait-locked for the whole session,
/// because the lock was chosen from that one reading.
///
/// An app that wants no lock at all never calls [install].
class WindowOrientationLock with WidgetsBindingObserver {
  /// Creates a lock reading [_view]. [install] is the usual way in.
  WindowOrientationLock(
    this._view, {
    this.breakpoints = const CarinaBreakpoints(),
  });

  /// Installs the observer on the binding and applies the lock for the window
  /// as it is now.
  static Future<WindowOrientationLock> install({
    CarinaBreakpoints breakpoints = const CarinaBreakpoints(),
  }) async {
    final binding = WidgetsBinding.instance;
    final lock = WindowOrientationLock(
      binding.platformDispatcher.views.first,
      breakpoints: breakpoints,
    );
    binding.addObserver(lock);
    await lock.apply();
    return lock;
  }

  final FlutterView _view;

  /// The thresholds this lock asks. Only [CarinaBreakpoints.isTablet] is read.
  final CarinaBreakpoints breakpoints;

  List<DeviceOrientation>? _applied;

  @override
  void didChangeMetrics() => apply();

  /// Reads the window as it is now and sends the lock only when the answer
  /// moved: [didChangeMetrics] also fires for a keyboard inset and every
  /// resize frame, and the platform channel has no use for those.
  Future<void> apply() async {
    final size = _view.physicalSize / _view.devicePixelRatio;
    if (size.isEmpty) return; // a view with no size yet answers nothing
    final wanted = allowedOrientationsFor(size, breakpoints: breakpoints);
    // Both are const lists, so identity is the cheapest "did the answer move".
    if (identical(wanted, _applied)) return;
    _applied = wanted;
    await SystemChrome.setPreferredOrientations(wanted);
  }
}
