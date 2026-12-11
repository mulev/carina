import 'dart:async';

import '../utils/carina_logger.dart';
import 'item_progress.dart';
import 'item_progress_store.dart';

/// Reports where the user is right now, or null when nothing is open.
///
/// The app implements it: a reader asks its rendering engine, a course player
/// asks its lesson list. Carina only decides when to ask.
typedef CarinaProgressProbe = Future<ItemProgress?> Function();

/// Saves the position [probe] reports on a cadence, forcing the save at the
/// moments a position has to survive the app dying.
class ItemProgressTracker {
  /// Tracks [itemId], asking [probe] every [saveInterval] and persisting what
  /// it reports through [store].
  ItemProgressTracker({
    required this.itemId,
    required this.store,
    required this.probe,
    this.saveInterval = const Duration(seconds: 5),
  });

  /// The item whose position this tracker owns.
  final String itemId;

  /// Where a reported position is persisted.
  final ItemProgressStore store;

  /// What the app answers a cadence tick with.
  final CarinaProgressProbe probe;

  /// How often the cadence asks, once the position has been restored.
  final Duration saveInterval;

  /// True while something else owns the position — a seek, a chapter jump, a
  /// page animation. A probe answered mid-move reports where the user is not.
  bool isSuspended = false;

  Timer? _timer;
  ItemProgress? _lastSaved;
  bool _hasRestored = false;

  /// Whether the app has reported itself moved to the restored position.
  bool get hasRestored => _hasRestored;

  /// The stored position, for the app to resume from.
  ///
  /// Carina hands back the token exactly as it was given; what it means is
  /// the app's business.
  Future<ItemProgress?> restore() => store.read(itemId);

  /// Call once the app has actually moved to the restored position.
  ///
  /// Starts the cadence; before this, a probe would report the opening
  /// position and overwrite the one being restored.
  void markRestored() {
    _hasRestored = true;
    _timer?.cancel();
    _timer = Timer.periodic(saveInterval, (_) => saveNow());
  }

  /// One cadence tick. Unforced: the coalescer is allowed to drop it.
  Future<void> saveNow() async {
    if (!_hasRestored || isSuspended) return;
    try {
      final current = await probe();
      if (current == null || current == _lastSaved) return;
      if (await store.write(itemId: itemId, progress: current)) {
        _lastSaved = current;
      }
    } on Object catch (error, stack) {
      _swallow('Progress tick failed for $itemId', error, stack);
    }
  }

  /// The last chance to persist: skips the coalescing window.
  ///
  /// Pass [known] when the probe's source is already tearing down and can no
  /// longer answer.
  Future<void> saveFinal([ItemProgress? known]) async {
    try {
      final current = known ?? await probe();
      if (current == null) return;
      await store.write(itemId: itemId, progress: current, force: true);
      _lastSaved = current;
    } on Object catch (error, stack) {
      _swallow('Final progress save failed for $itemId', error, stack);
    }
  }

  /// Stops the cadence. The tracker saves nothing after this.
  void dispose() => _timer?.cancel();

  /// An autosave that failed must never take down the screen the user is on,
  /// which is why the donor swallows at `reader_progress_controller.dart:76-81`.
  void _swallow(String message, Object error, StackTrace stack) =>
      CarinaLogger.error(
        message,
        error: error,
        stackTrace: stack,
        channel: 'PROGRESS',
      );
}
