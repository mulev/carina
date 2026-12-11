/// Where an app may teach, and how much it may ever teach there.
///
/// A surface can only teach as many lessons as it has room for; the engine
/// refuses the rest rather than queueing them. Carina ships no surface list —
/// fablum's `reader`, `audioPlayer`, `library`, `catalog` and `car` are an
/// app's vocabulary, not a framework's — so an app declares its own as
/// constants:
///
/// ```dart
/// abstract final class Surfaces {
///   static const reader = GuidanceSurface('reader', earnedCap: 2);
///   static const player = GuidanceSurface('audio_player', unconditionalCap: 1);
///   static const car = GuidanceSurface('car'); // muted
/// }
/// ```
///
/// [id] is what the `[Guidance]` log and the ledger's keys carry, so it is
/// given rather than derived — a Dart symbol rename must not move a stored
/// key, and it is why two surfaces are equal when their ids are.
class GuidanceSurface {
  /// A surface called [id] that may show [unconditionalCap] lessons on a
  /// first open and [earnedCap] lessons the user's behaviour asks for.
  ///
  /// Both budgets default to zero, which is a muted surface — see [isMuted].
  const GuidanceSurface(
    this.id, {
    this.unconditionalCap = 0,
    this.earnedCap = 0,
  });

  /// The stored name of this surface.
  final String id;

  /// How many [GuidanceTier.unconditional] lessons may ever fire here.
  final int unconditionalCap;

  /// How many [GuidanceTier.earned] lessons may ever fire here.
  final int earnedCap;

  /// How many [tier] lessons this surface may ever show.
  int capFor(GuidanceTier tier) => switch (tier) {
    GuidanceTier.unconditional => unconditionalCap,
    GuidanceTier.earned => earnedCap,
  };

  /// A surface that may never teach.
  ///
  /// The engine refuses it by name rather than by cap, so a prohibition reads
  /// as one in the log instead of looking like an exhausted budget. fablum's
  /// car head unit is the case: a note on a projected screen is an
  /// instruction to look away from the road, which is a different fact from
  /// "this surface has taught enough already".
  bool get isMuted => unconditionalCap == 0 && earnedCap == 0;

  @override
  bool operator ==(Object other) => other is GuidanceSurface && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'GuidanceSurface($id)';
}

/// Whether a lesson fires on a first open or has to be earned by use.
///
/// Earned lessons share one lifetime budget across every surface, so the tier
/// is stored with each shown lesson rather than derived from a catalog.
enum GuidanceTier {
  /// Fires the first time its surface opens.
  unconditional('unconditional'),

  /// Fires only once the user's behaviour asks for it.
  earned('earned');

  const GuidanceTier(this.value);

  /// The string the ledger stores and the analytics event carries.
  ///
  /// Spelled out rather than taken from `.name`, so renaming the Dart symbol
  /// cannot rewrite rows already in a user's store.
  final String value;
}
