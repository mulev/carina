/// Decides whether an item write must reach the database.
///
/// One slot, the most recent write only: a write for another item always
/// lands, and nothing accumulates per item in the collection. The donor
/// coalesces on the same slot because its reader autosaves every five seconds
/// (`book_progress_repository.dart:18-22`), but the rule is about any
/// high-frequency partial write to one item, so carina keeps it and drops the
/// reading vocabulary.
class ItemWriteCoalescer {
  /// Takes the window, and the [clock] a test drives instead of waiting.
  ItemWriteCoalescer({
    this.minWriteInterval = defaultMinWriteInterval,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Shortest gap between two persisted writes for the same item. Below the
  /// five-second autosave cadence the donor's reader uses on purpose: a
  /// caller's deliberate rhythm must not be the thing this throttles.
  static const Duration defaultMinWriteInterval = Duration(seconds: 2);

  /// The window this instance enforces.
  final Duration minWriteInterval;

  final DateTime Function() _clock;

  String? _lastId;
  Map<String, Object?>? _lastValues;
  int _lastWriteMs = 0;

  /// Whether this call must reach the database.
  ///
  /// Nulls carry no special meaning here: a values map is just values, and a
  /// nullable column — a resume token, say — is an ordinary one. A caller
  /// clearing state that must survive passes [force], which is what
  /// `ItemProgressStore.write` does for a null progress.
  bool shouldWrite(
    String id,
    Map<String, Object?> values, {
    bool force = false,
  }) {
    if (force) return true;
    if (id != _lastId) return true;
    if (_sameAsLast(values)) return false;
    return _clock().millisecondsSinceEpoch - _lastWriteMs >=
        minWriteInterval.inMilliseconds;
  }

  /// Records that a write landed, so the next call measures from here.
  ///
  /// Called after the write, so a thrown update leaves the next call free —
  /// the donor's ordering (`book_progress_repository.dart:79-82`), kept
  /// deliberately.
  void recordWrite(String id, Map<String, Object?> values) {
    _lastId = id;
    _lastValues = Map.unmodifiable(values);
    _lastWriteMs = _clock().millisecondsSinceEpoch;
  }

  // Compared entry by entry rather than through an encoded form: the dropped
  // path is the hot one, and it must not allocate.
  bool _sameAsLast(Map<String, Object?> values) {
    final last = _lastValues;
    if (last == null || last.length != values.length) return false;
    for (final entry in values.entries) {
      if (!last.containsKey(entry.key) || last[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }
}
