import 'package:shared_preferences/shared_preferences.dart';

import 'guidance_lesson.dart';
import 'guidance_surface.dart';

/// Why a lesson may or may not be offered. [fresh] is the only status that
/// can.
enum GuidanceLedgerStatus {
  /// Never closed — the lesson is available.
  fresh,

  /// This build showed it. Counts against the earned budget.
  shown,

  /// A migration retired it: something else already taught it. Never counts
  /// against anything.
  retired,
}

/// Remembers, per lesson, how many times it was offered and whether it is
/// closed.
///
/// Three facts live here, under three prefixes, because conflating them
/// breaks the earned budget: "this build put it on screen" is only an offer,
/// "this build taught it" is counted, and "something before carina taught it"
/// is not. Storing the tier as the *value* of a shown key lets [shownCount]
/// answer in one pass with no catalog lookup, and keeps the ledger working
/// for ids whose catalog entries do not exist yet — which an upgrade
/// migration depends on.
///
/// **Writes and resets reach the store in call order.** Every method touches
/// the store immediately after its one `await _prefs`, and multiple awaiters
/// of one future resume in the order they registered, so a [markShown] called
/// before a [reset] always reaches the store before that reset reads its key
/// list — and the reset removes it. No await may sit between that `await
/// _prefs` and the store touch: that is what would let a write land after the
/// scan and bring back a key the reset removed. The ordering holds once the
/// store is warm, which the first ask of a launch does long before any
/// re-arm; the very first `SharedPreferences.getInstance()` of a process pays
/// for the load and resumes behind callers that arrived after it.
///
/// Carries no migration of its own. An app upgrading from a tour of its own
/// registers a migration with `CarinaRegistry`'s runner that calls
/// [markRetired] for each lesson that tour already taught. Retiring rather
/// than marking shown is what stops a migration spending an upgrader's earned
/// budget.
class GuidanceLedger {
  /// Keys the three facts under the three prefixes.
  ///
  /// An app adopting carina with its own tour already shipped passes the
  /// prefixes its releases wrote, and the ledger reads what those users have
  /// already been taught instead of starting empty and teaching everything a
  /// second time. All three stay private, so a test fake or an adopter's
  /// subclass that `implements` this class grows no member for them.
  GuidanceLedger({
    String offeredPrefix = 'carina_guidance_offered_',
    String shownPrefix = 'carina_guidance_shown_',
    String retiredPrefix = 'carina_guidance_retired_',
  }) : _offeredPrefix = offeredPrefix,
       _shownPrefix = shownPrefix,
       _retiredPrefix = retiredPrefix;

  final String _offeredPrefix;
  final String _shownPrefix;
  final String _retiredPrefix;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Reads both closing prefixes. `retired` wins if somehow both are set.
  Future<GuidanceLedgerStatus> statusFor(String lessonId) async {
    final prefs = await _prefs;
    if (prefs.getBool('$_retiredPrefix$lessonId') ?? false) {
      return GuidanceLedgerStatus.retired;
    }
    return prefs.getString('$_shownPrefix$lessonId') == null
        ? GuidanceLedgerStatus.fresh
        : GuidanceLedgerStatus.shown;
  }

  /// Records that [lesson] was taught.
  ///
  /// Takes the whole lesson, not an id, because the tier is written alongside
  /// it — that is what lets [shownCount] answer without re-reading a catalog.
  Future<void> markShown(GuidanceLesson lesson) async {
    final prefs = await _prefs;
    await prefs.setString('$_shownPrefix${lesson.id}', lesson.tier.value);
  }

  /// How many times this build has put [lessonId] on screen.
  ///
  /// Zero after a reset, which is what tells a racing [markOffered] that its
  /// write is gone.
  Future<int> offerCount(String lessonId) async {
    final prefs = await _prefs;
    return prefs.getInt('$_offeredPrefix$lessonId') ?? 0;
  }

  /// Records one offer of [lesson] and answers how many it has now had.
  ///
  /// Closes the lesson in the same turn the count reaches [offerCap]: one the
  /// product has already put in front of the user that many times is spent
  /// however it ended. Both writes reach the cache before this method's first
  /// await, so a reset scanning the store cannot land between them.
  Future<int> markOffered(
    GuidanceLesson lesson, {
    required int offerCap,
  }) async {
    final prefs = await _prefs;
    final next = (prefs.getInt('$_offeredPrefix${lesson.id}') ?? 0) + 1;
    await Future.wait([
      prefs.setInt('$_offeredPrefix${lesson.id}', next),
      if (next >= offerCap)
        prefs.setString('$_shownPrefix${lesson.id}', lesson.tier.value),
    ]);
    return next;
  }

  /// Records that the user learned this elsewhere — from an onboarding flow
  /// that shipped before carina, say.
  ///
  /// Stores no tier: retired entries are never counted, and a migration runs
  /// before the catalog entries it names necessarily exist.
  Future<void> markRetired(String lessonId) async {
    final prefs = await _prefs;
    await prefs.setBool('$_retiredPrefix$lessonId', true);
  }

  /// How many lessons of [tier] this build actually taught.
  Future<int> shownCount({required GuidanceTier tier}) async {
    final prefs = await _prefs;
    return prefs
        .getKeys()
        .where((key) => key.startsWith(_shownPrefix))
        .where((key) => prefs.getString(key) == tier.value)
        .length;
  }

  /// Clears all three prefixes.
  ///
  /// "Show guidance again" means all of them, including the ones a migration
  /// retired and the offers that never landed.
  Future<void> reset() async {
    final prefs = await _prefs;
    final keys = prefs
        .getKeys()
        .where(
          (key) =>
              key.startsWith(_offeredPrefix) ||
              key.startsWith(_shownPrefix) ||
              key.startsWith(_retiredPrefix),
        )
        .toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}
