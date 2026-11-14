/// One subsystem's registration: how to bring it up, how to take its own
/// partial state back down, and whether a failure here stops the launch.
final class CarinaRegistration {
  /// Declares a registration named [id].
  const CarinaRegistration({
    required this.id,
    required this.apply,
    this.rollback,
    this.isRequired = false,
  });

  /// Stable name — returned when this registration is the one that failed.
  final String id;

  /// Brings the subsystem up.
  final Future<void> Function() apply;

  /// Takes this registration's own partial state back down, so a failed
  /// `apply` leaves nothing half-registered. Null for a subsystem with no
  /// teardown — the failure path skips it.
  final void Function()? rollback;

  /// Whether a failure here stops the launch.
  ///
  /// False by default: a subsystem is not worth a launch failure. Mark the one
  /// the app cannot honestly run without — the crash reporter, usually, since
  /// everything after it fails silently otherwise.
  final bool isRequired;
}

/// Tier 3 of the override model: the subsystems an app brings up before its
/// first frame.
abstract final class CarinaRegistry {
  /// Applies [registrations] in order, keeping every one that came up.
  ///
  /// Returns the id of the first **required** registration that threw, or null
  /// when the launch may continue. Never throws: the caller decides what to do
  /// with the id instead of being thrown at.
  ///
  /// A failure rolls back only the registration that failed — its neighbours
  /// keep running, because a session that loses the subsystems it has to one
  /// that never came up is blind in more places than it needs to be. An
  /// optional failure is skipped and the ones behind it are still applied; a
  /// required one returns here and the rest are never reached.
  ///
  /// [onError] receives every failure, required or not. Without it the error
  /// is dropped.
  ///
  /// [onApplied] fires after each registration goes live, in declaration
  /// order, so a caller can act the moment a particular subsystem is up. It
  /// runs inside the same guard as `apply`, so a callback that throws is
  /// handled as that registration failing rather than buying a second `try`
  /// for a case no caller has.
  static Future<String?> register(
    List<CarinaRegistration> registrations, {
    void Function(String id, Object error, StackTrace stack)? onError,
    void Function(String id)? onApplied,
  }) async {
    for (final registration in registrations) {
      try {
        await registration.apply();
        onApplied?.call(registration.id);
      } on Object catch (error, stack) {
        // A rollback that throws must not strand the registrations behind it.
        try {
          registration.rollback?.call();
        } on Object catch (_) {}
        onError?.call(registration.id, error, stack);
        if (registration.isRequired) return registration.id;
      }
    }
    return null;
  }
}
