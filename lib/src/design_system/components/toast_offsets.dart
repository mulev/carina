import 'package:flutter/foundation.dart';

import '../theme/spacing.dart';
import 'frame_safe_notifier.dart';

/// Logical pixels of the window's bottom edge occupied by docked app content.
/// Zero when nothing is docked.
///
/// Written by app content that owns the bottom edge — a mini-player bar, a
/// now-reading strip, a debug bar — which measures itself and publishes the
/// result while it is mounted. Read by [CarinaToastStack]'s consumers before
/// they ask for a toast's offset.
///
/// The value is measured from the **window's** bottom edge, so it includes any
/// system inset the docked surface paints through: a bar that runs behind a
/// transparent navigation bar publishes its full height, inset and all. A
/// reader therefore takes `max(systemInset, dock)` rather than their sum,
/// which would count that inset twice.
///
/// This cannot be a `MediaQuery` value. A toast is an `OverlayEntry`, so it
/// builds in the `Overlay` above the route's content — a sibling of, never a
/// descendant of, the subtree that holds the bar. Nothing in the toast's
/// ancestry measures the bar, and no `MediaQuery` inset reports it, because
/// the bar is app content rather than a system inset.
///
/// [CarinaToastController] is the mirror image of this notifier: it publishes
/// toast height outward so app content can lift itself. This one publishes app
/// content height inward so the overlay can lift itself.
///
/// [ValueNotifier]'s setter short-circuits on an equal value, so a writer may
/// republish the same height every frame without waking a single listener.
///
/// Its notification is frame-safe (see [CarinaFrameSafeNotifier]): a bar
/// publishes its zero from `dispose`, mid-unmount, where a listener cannot
/// rebuild, so that dispatch lands at the end of the frame instead. The value
/// itself is always current.
class CarinaBottomDock extends ValueNotifier<double>
    with CarinaFrameSafeNotifier {
  CarinaBottomDock._() : super(0);

  /// The single process-wide dock height.
  static final instance = CarinaBottomDock._();
}

/// Logical pixels reserved by the live toast stack. Zero when none is visible.
///
/// Screens wrap their body in `CarinaToastBody` to get the same push-up
/// behaviour as Material's fixed `SnackBar` while keeping the floating card.
///
/// Written by [CarinaToastStack], which recomputes it as entries come and go —
/// including from a toast's `dispose` — so its notification is frame-safe.
class CarinaToastController extends ValueNotifier<double>
    with CarinaFrameSafeNotifier {
  CarinaToastController._() : super(0);

  /// The single process-wide reservation.
  static final instance = CarinaToastController._();
}

/// Tracks the live toast entries and computes each one's offset above a base
/// inset, keeping [CarinaToastController] in sync with the whole stack.
///
/// Bookkeeping for `CarinaToast`: an app has no reason to register an entry by
/// hand.
class CarinaToastStack extends ChangeNotifier with CarinaFrameSafeNotifier {
  CarinaToastStack._();

  /// The single process-wide stack.
  static final instance = CarinaToastStack._();

  final List<({int id, double height})> _entries = [];
  int _nextId = 0;

  /// Registers a new toast and returns a unique id for its entry.
  ///
  /// Does not notify: the widget reads the current stack state on its first
  /// build, so no notification is needed during `initState`.
  int register() {
    final id = _nextId++;
    _entries.add((id: id, height: 0));
    return id;
  }

  /// Records the measured height of the entry [id].
  void updateHeight(int id, double height) {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index < 0) return;
    _entries[index] = (id: id, height: height);
    _syncController();
    notifyListeners();
  }

  /// Removes the entry [id], on dismissal or on dispose.
  ///
  /// Safe to call twice for one id — the second call is a no-op, which is what
  /// keeps `dispose` from notifying again after `_dismiss` already removed it.
  void remove(int id) {
    final before = _entries.length;
    _entries.removeWhere((entry) => entry.id == id);
    if (_entries.length == before) return;
    _syncController();
    notifyListeners();
  }

  /// Cumulative bottom position for [id], anchored above [baseInset].
  ///
  /// Earlier-registered toasts sit lower; each later one stacks above.
  double bottomOffsetFor(int id, double baseInset) {
    var offset = baseInset + CarinaSpacing.lg;
    for (final entry in _entries) {
      if (entry.id == id) break;
      offset += entry.height + CarinaSpacing.sm;
    }
    return offset;
  }

  void _syncController() {
    if (_entries.isEmpty) {
      CarinaToastController.instance.value = 0;
      return;
    }
    final total = _entries.fold(0.0, (sum, entry) => sum + entry.height);
    final gaps = (_entries.length - 1) * CarinaSpacing.sm;
    CarinaToastController.instance.value = total + gaps + CarinaSpacing.lg;
  }
}
