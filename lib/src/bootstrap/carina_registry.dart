/// One subsystem's registration: how to bring it up, and how to take it back
/// down when a later one fails.
final class CarinaRegistration {
  /// Declares a registration named [id].
  const CarinaRegistration({
    required this.id,
    required this.apply,
    this.rollback,
  });

  /// Stable name — returned when this registration is the one that failed.
  final String id;

  /// Brings the subsystem up.
  final Future<void> Function() apply;

  /// Takes it back down, so a later failure leaves nothing half-registered.
  /// Null for a subsystem with no teardown — the undo pass skips it.
  final void Function()? rollback;
}

/// Tier 3 of the override model: the subsystems an app brings up before its
/// first frame.
abstract final class CarinaRegistry {
  /// Applies [registrations] in order, all or nothing.
  ///
  /// Returns null when every one went live, or the id of the one that threw —
  /// after rolling back, in reverse order, everything already applied. Never
  /// throws: a subsystem is not worth a launch failure, and a half-registered
  /// one ("crash reporting is live but performance is silently a no-op") is
  /// worse to debug than one that is off. The caller decides what to do with
  /// the id instead of being thrown at.
  ///
  /// [onError] receives the failure. Without it the error is dropped — by then
  /// the reporter it would have gone to may itself have been rolled back.
  static Future<String?> register(
    List<CarinaRegistration> registrations, {
    void Function(String id, Object error, StackTrace stack)? onError,
  }) async {
    final applied = <CarinaRegistration>[];
    for (final registration in registrations) {
      try {
        await registration.apply();
        applied.add(registration);
      } on Object catch (error, stack) {
        for (final done in applied.reversed) {
          // A rollback that throws must not strand the rollbacks behind it.
          try {
            done.rollback?.call();
          } on Object catch (_) {}
        }
        onError?.call(registration.id, error, stack);
        return registration.id;
      }
    }
    return null;
  }
}
