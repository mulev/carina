import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'guidance_progress.dart';

/// Counts the behaviour that earns a lesson.
///
/// Separate from the ledger on purpose: the ledger remembers what the product
/// has already taught, this remembers what the user has already done. Both
/// facts are needed to decide whether a lesson is still worth giving, and
/// neither belongs in the other's class.
///
/// Every counter is cumulative over the app's whole life and survives a
/// restart, because the screen that counts the third chapter is a different
/// instance from the one that will be offered the lesson.
///
/// **[increment] is behaviour; [set] is state.** A re-arm clears every
/// incremented counter and every used feature, and keeps every counter
/// written with [set]. An app counts chapters with [increment] and records
/// how many items are on the shelf with [set] — clearing the second would
/// report an empty collection and permanently disqualify the lesson that
/// waits for a full one, which is the opposite of a re-arm.
class GuidanceProgressTracker {
  /// Keys counters, state and used-flags under the three prefixes.
  ///
  /// An app adopting carina passes the prefixes its own tip engine already
  /// wrote, and the behaviour its users have already built up counts from
  /// the first launch on carina instead of starting at zero. All three stay
  /// private, so a test fake or an adopter's subclass that `implements` this
  /// class grows no member for them.
  ///
  /// A used-flag prefix may nest inside the counter prefix — fablum's
  /// `tip_progress_used_` sits inside its `tip_progress_` — because a flag is
  /// resolved by its boolean value before any counter prefix is considered.
  /// The counter and state prefixes must not nest in each other: both hold
  /// numbers, so nothing could tell which one a key belongs to, and [reset]
  /// would clear the state it exists to keep. [stateKeys] is the way out for
  /// an app whose releases already wrote a state value *inside* its counter
  /// prefix — fablum's `tip_progress_book_count`: the key is named outright,
  /// so [set] writes it, [snapshot] reads it back under its own name and
  /// [reset] keeps it, wherever it sits.
  GuidanceProgressTracker({
    this._counterPrefix = 'carina_guidance_counter_',
    this._statePrefix = 'carina_guidance_state_',
    this._usedPrefix = 'carina_guidance_used_',
    Map<String, String> stateKeys = const {},
  }) : _stateKeys = stateKeys,
       _stateNames = {
         for (final MapEntry(:key, :value) in stateKeys.entries) value: key,
       };

  final String _counterPrefix;
  final String _statePrefix;
  final String _usedPrefix;

  /// Counter name ⇒ the stored key the app already uses for it.
  final Map<String, String> _stateKeys;

  /// The same, read back: stored key ⇒ counter name.
  final Map<String, String> _stateNames;

  /// The feature most recently recorded as used, for a host with a
  /// presentation on screen right now.
  ///
  /// A notifier rather than a poll: the completion exit has to answer in the
  /// turn the control is used, and the alternative — a widget re-reading
  /// preferences on a clock — is the timed read window these exits replaced.
  ///
  /// Never fires for a fact a reset dropped: [recordFeatureUsed] returns
  /// before this is touched, so a use the product just refunded cannot
  /// resolve a presentation the same run is taking down. [reset] clears it,
  /// so null reads as "nothing used since the last re-arm" rather than as
  /// "unknown".
  ///
  /// Not disposed. One tracker lives for the app's whole life, so there is no
  /// owner to dispose it and nothing to leak.
  final ValueNotifier<GuidanceFeature?> featureUsed = ValueNotifier(null);

  /// How many resets are erasing the counters right now.
  ///
  /// Only [recordFeatureUsed] checks it, because the used-flags are the only
  /// facts that *disqualify* a lesson: one that lands after the scan leaves
  /// an earned lesson permanently refused, which is what the reset was
  /// undoing. A counter is a qualifier, and each re-reads the store after its
  /// own await before writing, so one that lands mid-reset writes its own
  /// amount — not the total that was just cleared.
  ///
  /// A count rather than a flag: a "show guidance again" action acts without
  /// navigating and can be invoked twice, and a flag cleared by whichever run
  /// finished first would reopen the window while the other is still removing
  /// keys.
  int _resetsInFlight = 0;

  /// Adds [by] to the counter called [counter]. Behaviour: a re-arm clears
  /// it.
  Future<void> increment(String counter, {num by = 1}) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_counterPrefix$counter';
    await _write(prefs, key, _read(prefs, key) + by);
  }

  /// Records [value] as the current value of the counter called [counter].
  ///
  /// State rather than behaviour: a re-arm keeps it. Use this for a number
  /// the app can re-derive and that can go down — how many items are on the
  /// shelf, how many catalogs are saved.
  Future<void> set(String counter, num value) async {
    final prefs = await SharedPreferences.getInstance();
    await _write(prefs, _stateKeys[counter] ?? '$_statePrefix$counter', value);
  }

  /// Records that the user found [feature] on their own.
  ///
  /// Drops the fact while a reset is erasing the counters — see
  /// [_resetsInFlight]. "Show guidance again" means the product is willing to
  /// teach this control once more.
  Future<void> recordFeatureUsed(GuidanceFeature feature) async {
    if (_resetsInFlight > 0) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_usedPrefix${feature.value}', true);
    // After the write, not before it: a listener that answers by reading the
    // store has to find the fact this call is announcing.
    featureUsed.value = feature;
  }

  /// One read of every counter, for the engine to hand to the triggers.
  Future<GuidanceProgress> snapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final counters = <String, num>{};
    final used = <GuidanceFeature>{};
    for (final key in prefs.getKeys()) {
      // The used-flags come first, and only for a `true` boolean: an app's
      // own layout may nest its used prefix inside its counter prefix, and
      // the counter branch would otherwise read a flag as a counter worth
      // zero — losing the one fact that disqualifies a lesson.
      if (key.startsWith(_usedPrefix) && (prefs.getBool(key) ?? false)) {
        used.add(GuidanceFeature(key.substring(_usedPrefix.length)));
      } else if (_stateNames.containsKey(key)) {
        // Ahead of both prefixes: a named key may sit inside either, and the
        // name the app asked for is the name it reads back.
        counters[_stateNames[key]!] = _read(prefs, key);
      } else if (key.startsWith(_counterPrefix)) {
        counters[key.substring(_counterPrefix.length)] = _read(prefs, key);
      } else if (key.startsWith(_statePrefix)) {
        counters[key.substring(_statePrefix.length)] = _read(prefs, key);
      }
    }
    return GuidanceProgress(counters: counters, usedFeatures: used);
  }

  /// Forgets everything the user did, so "show guidance again" re-arms the
  /// earned lessons instead of leaving them permanently disqualified by a
  /// control the user once found.
  ///
  /// Counters written with [set] stay: they are not behaviour, they are what
  /// is true right now. Deleting them would tell the engine the collection is
  /// empty and disqualify the lesson that waits for a full one — the opposite
  /// of a re-arm — and nothing writes them back until the app recomputes.
  Future<void> reset() async {
    _resetsInFlight++;
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs
          .getKeys()
          .where(
            (key) =>
                !_stateNames.containsKey(key) &&
                (key.startsWith(_counterPrefix) || key.startsWith(_usedPrefix)),
          )
          .toList();
      for (final key in keys) {
        await prefs.remove(key);
      }
      // Inside the try, after the loop: a reset that threw half way through
      // left some keys behind, and the notifier should agree with the store
      // rather than claim a clean slate the store does not have.
      featureUsed.value = null;
    } finally {
      _resetsInFlight--;
    }
  }

  /// A counter's stored value, or zero when nothing is stored under [key].
  num _read(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    return value is num ? value : 0;
  }

  /// Keeps a whole number whole. An app that counts chapters reads back an
  /// `int`, so a value it hands to a format string is not suddenly `3.0`.
  Future<void> _write(SharedPreferences prefs, String key, num value) =>
      value is int
      ? prefs.setInt(key, value)
      : prefs.setDouble(key, value.toDouble());
}
