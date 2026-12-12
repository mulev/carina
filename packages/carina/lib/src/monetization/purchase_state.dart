/// Where a purchase or restore currently is.
enum PurchaseState {
  /// Nothing in flight.
  idle,

  /// A purchase is in flight.
  purchasing,

  /// A purchase completed.
  purchased,

  /// A restore returned an owned purchase.
  restored,

  /// The last operation failed.
  error,

  /// A restore is in flight.
  restoring,
}

/// How a restore ended.
///
/// The restore resolves through a single completer, and `restorePurchases`
/// collapses everything that is not [restored] to `false`. The distinction is
/// kept anyway, because "nothing to restore" and "the store threw" read the
/// same from the return value and differently in the log.
enum RestoreOutcome {
  /// The store returned at least one owned purchase.
  restored('restored'),

  /// The restore ran and there was nothing to restore.
  empty('empty'),

  /// The user backed out before it resolved.
  canceled('canceled'),

  /// The store threw, or the purchase stream errored mid-restore.
  failed('failed');

  const RestoreOutcome(this.value);

  /// The name this outcome carries in the log.
  final String value;
}
