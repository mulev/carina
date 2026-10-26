import 'package:flutter/foundation.dart';

/// Whether the user may do the thing they are about to do.
///
/// Carina never decides this. The app implements the rule; carina asks. The
/// two donors prove why: fablum gates on a count of items, komiro on a set of
/// formats, and neither number nor set can live in a framework that ships no
/// domain. What does live here is the question — one predicate every surface
/// in this facet consults, and nothing else.
///
/// Implementations are a [Listenable] because a purchase changes the answer
/// while a screen is on it.
abstract interface class CarinaEntitlement implements Listenable {
  /// Whether the user has paid — purchased, subscribed, or bought the app.
  bool get isEntitled;

  /// The app's rule.
  ///
  /// [subject] is an app payload carried through untouched — an `ItemKind`, a
  /// `CarinaItem`, a format name, whatever the rule reasons about. [quantity]
  /// is how many the caller is about to add.
  bool allows({Object? subject, int quantity = 1});

  /// Called when the store confirms a purchase or a restore.
  ///
  /// Implementations persist whatever they need to; carina's own
  /// `StoredEntitlement` writes a flag to `SharedPreferences`.
  Future<void> grant();
}

/// The always-entitled case: `MonetizationStrategy.paidUpfront`, and any app
/// that compiles the facet in but charges nothing.
class UnmeteredEntitlement implements CarinaEntitlement {
  /// Declares the degenerate rule: everything is allowed, always.
  const UnmeteredEntitlement();

  @override
  bool get isEntitled => true;

  @override
  bool allows({Object? subject, int quantity = 1}) => true;

  @override
  Future<void> grant() async {}

  /// Nothing ever changes, so a listener would never be called.
  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
