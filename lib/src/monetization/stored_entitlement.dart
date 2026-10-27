import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'entitlement.dart';

/// An app's rule, without a whole [CarinaEntitlement] implementation behind
/// it.
///
/// Receives the entitlement it was installed on, so a rule can read
/// `isEntitled` before deciding — which is what nearly every rule does first.
typedef EntitlementRule =
    bool Function(CarinaEntitlement entitlement, Object? subject, int quantity);

/// A granted entitlement that survives a relaunch.
///
/// The generic half of the donor's `UnlockService`: a persisted flag, a
/// notification when it changes, and the first-run grant that let pre-paywall
/// installs keep what they had. The count, the cap and the database query that
/// fed it stay in the app — [grantOnFirstRun] is the seam they come back
/// through.
class StoredEntitlement extends ChangeNotifier implements CarinaEntitlement {
  /// Persists under [key], applying [rule] to every [allows] question.
  ///
  /// [grantOnFirstRun] is asked once, on the launch that finds no stored flag
  /// at all: an app that shipped before it charged answers "yes, this install
  /// predates monetization". Null means nobody is grandfathered.
  ///
  /// [key] names the preference holding the flag. An app adopting carina with
  /// paying users already on it passes the key those releases wrote, and a
  /// purchase made before the upgrade is read back instead of lost — the
  /// default `carina_entitled` would report every one of them un-entitled and
  /// ask them to buy again. It stays private, so a test fake or an adopter's
  /// subclass that `implements` this class grows no member for it.
  StoredEntitlement({
    EntitlementRule? rule,
    Future<bool> Function()? grantOnFirstRun,
    String key = 'carina_entitled',
  }) : _rule = rule,
       _grantOnFirstRun = grantOnFirstRun,
       _key = key;

  final String _key;
  final EntitlementRule? _rule;
  final Future<bool> Function()? _grantOnFirstRun;

  bool _isEntitled = false;

  @override
  bool get isEntitled => _isEntitled;

  @override
  bool allows({Object? subject, int quantity = 1}) =>
      _rule?.call(this, subject, quantity) ?? _isEntitled;

  /// Reads the persisted flag.
  ///
  /// On the very first run — no key at all — asks the app whether this install
  /// predates monetization, and writes the answer either way, so the question
  /// is never asked twice.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.containsKey(_key);
    _isEntitled = prefs.getBool(_key) ?? false;
    if (seen) return;
    if (await (_grantOnFirstRun?.call() ?? Future.value(false))) {
      await grant();
    } else {
      await prefs.setBool(_key, false);
    }
  }

  @override
  Future<void> grant() => _write(true);

  /// Takes the entitlement back.
  ///
  /// The donor's `clearPremium`: what a debug overlay calls to see the free
  /// state again, and what an app calls when its own backend says the purchase
  /// was refunded.
  Future<void> revoke() => _write(false);

  Future<void> _write(bool entitled) async {
    _isEntitled = entitled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, entitled);
    notifyListeners();
  }
}
