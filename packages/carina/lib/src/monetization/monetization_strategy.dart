/// How an app charges, and therefore what the facet wires up.
enum MonetizationStrategy {
  /// The facet is compiled in but charges nothing. No store is queried.
  none,

  /// One non-consumable product unlocks everything, forever.
  lifetimeUnlock,

  /// One or more auto-renewing products.
  subscription,

  /// The binary itself is paid; there is nothing to buy in-app.
  paidUpfront;

  /// Whether the store must be reachable for this strategy to function.
  bool get requiresStore => this == lifetimeUnlock || this == subscription;

  /// Whether the user is entitled without ever completing a purchase.
  bool get entitledWithoutPurchase => this == none || this == paidUpfront;
}
