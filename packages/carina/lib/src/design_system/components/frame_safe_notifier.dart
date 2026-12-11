import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Dispatches a notification only when a listener may legally react to it.
///
/// A value written from `State.dispose` changes inside `BuildOwner.lockState`
/// (framework.dart:3344), whose documented purpose is to stop `dispose` from
/// calling `setState`. In a debug build the rebuild is *dropped* rather than
/// deferred: `markNeedsBuild` throws before it marks the element dirty
/// (framework.dart:5374-5383) and [ChangeNotifier] catches that per listener
/// (change_notifier.dart:433-445), so the listener is told and nothing on
/// screen changes. In release the throw is compiled out with its enclosing
/// `assert`, the element is marked dirty, and no frame is scheduled — so the
/// rebuild waits for whatever frame happens next.
///
/// Two writers publish exactly that way: the bottom dock's zero when a docked
/// bar unmounts, and the toast stack's removal from a toast's `dispose`. The
/// reader that showed it upstream was a grid shelf, which kept removing the
/// bottom view padding after the bar was gone and left the FAB inside the
/// system inset.
///
/// Only the dispatch moves. The value is already current for anyone reading it
/// synchronously, and a write from a post-frame callback, an animation tick or
/// an async callback notifies in the same turn it always did.
///
/// Deferring the dispatch rather than capturing the listener list is
/// deliberate: `super.notifyListeners()` reads the list as it stands when it
/// runs, so a listener that unsubscribed in the meantime — a
/// [ValueListenableBuilder] disposed in the same unmount — is never called,
/// and `setState` after dispose cannot happen.
mixin CarinaFrameSafeNotifier on ChangeNotifier {
  @override
  void notifyListeners() {
    switch (SchedulerBinding.instance.schedulerPhase) {
      // Build, layout and unmount. `setState` throws here.
      case SchedulerPhase.persistentCallbacks:
        SchedulerBinding.instance.addPostFrameCallback(
          (_) => super.notifyListeners(),
        );
      // Everything else is either outside a frame or before its build, so a
      // listener's `setState` is legal and lands in the frame being prepared —
      // `midFrameMicrotasks` is set at the end of `handleBeginFrame`
      // (scheduler/binding.dart:1272) and `handleDrawFrame` builds afterwards
      // (:1343), so deferring there would cost a frame for nothing.
      case SchedulerPhase.idle:
      case SchedulerPhase.transientCallbacks:
      case SchedulerPhase.midFrameMicrotasks:
      case SchedulerPhase.postFrameCallbacks:
        super.notifyListeners();
    }
  }
}
