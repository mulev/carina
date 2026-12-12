/// A feature a lesson exists to teach.
///
/// Using one disqualifies its lesson for good: a note explaining a control
/// the user already found is a tour again, only later.
///
/// [value] is the stored fact, given rather than derived, so a rename of the
/// app's Dart symbol cannot silently re-arm a lesson the user disqualified —
/// which is why equality is by that string and not by identity.
class GuidanceFeature {
  /// A feature stored under [value].
  const GuidanceFeature(this.value);

  /// The key suffix this feature is stored under.
  final String value;

  @override
  bool operator ==(Object other) =>
      other is GuidanceFeature && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'GuidanceFeature($value)';
}

/// What the user has done, as of one read of the store.
///
/// A value rather than a live view, because a lesson's trigger has to answer
/// synchronously while the engine is deciding — the read happens once, before
/// the catalog is walked.
class GuidanceProgress {
  /// A snapshot holding [counters] and [usedFeatures].
  const GuidanceProgress({
    this.counters = const {},
    this.usedFeatures = const {},
  });

  /// Cumulative counters under app-chosen names.
  ///
  /// Carina counts nothing itself: what a name means, and what unit it is in,
  /// is the app's business.
  final Map<String, num> counters;

  /// Features the user has already found on their own.
  final Set<GuidanceFeature> usedFeatures;

  /// The counter stored under [name], or zero when the app has not written it
  /// yet.
  num counter(String name) => counters[name] ?? 0;

  /// Whether the user has already used [feature].
  bool hasUsed(GuidanceFeature feature) => usedFeatures.contains(feature);
}
