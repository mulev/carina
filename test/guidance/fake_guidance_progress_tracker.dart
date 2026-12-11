import 'package:carina/guidance.dart';
import 'package:flutter/foundation.dart';

/// An in-memory [GuidanceProgressTracker] for tests that are about what the
/// engine does with the counters rather than about how they are stored.
///
/// Ported from fablum's
/// `test/features/tips/services/fake_tip_progress_tracker.dart`. The donor's
/// three typed fields become the two maps the real tracker's two prefixes
/// keep apart — mirroring the contract rather than flattening it, because the
/// asymmetry [reset] relies on is the whole reason there are two.
class FakeGuidanceProgressTracker implements GuidanceProgressTracker {
  /// Counters written with [increment]: behaviour, cleared by [reset].
  final Map<String, num> counters = {};

  /// Counters written with [set]: current state, kept through [reset].
  final Map<String, num> state = {};

  /// Features recorded as used.
  final Set<GuidanceFeature> usedFeatures = {};

  @override
  final ValueNotifier<GuidanceFeature?> featureUsed = ValueNotifier(null);

  @override
  Future<void> increment(String counter, {num by = 1}) async =>
      counters[counter] = (counters[counter] ?? 0) + by;

  @override
  Future<void> set(String counter, num value) async => state[counter] = value;

  @override
  Future<void> recordFeatureUsed(GuidanceFeature feature) async {
    usedFeatures.add(feature);
    featureUsed.value = feature;
  }

  @override
  Future<GuidanceProgress> snapshot() async => GuidanceProgress(
    counters: {...counters, ...state},
    usedFeatures: usedFeatures,
  );

  /// Mirrors [GuidanceProgressTracker.reset]: [state] survives. Clearing it
  /// here would make this fake stricter than the contract and fail tests that
  /// pass in production.
  @override
  Future<void> reset() async {
    counters.clear();
    usedFeatures.clear();
    featureUsed.value = null;
  }
}
