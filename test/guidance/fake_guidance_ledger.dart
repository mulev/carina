import 'package:carina/guidance.dart';

/// An in-memory [GuidanceLedger] for tests that are about the engine's
/// decisions rather than about persistence.
///
/// Ported from fablum's `test/features/tips/services/fake_tip_ledger.dart`.
class FakeGuidanceLedger implements GuidanceLedger {
  /// Status per lesson id; anything absent reads as
  /// [GuidanceLedgerStatus.fresh].
  final Map<String, GuidanceLedgerStatus> statuses = {};

  /// Tier per lesson id this build actually showed — what [shownCount] counts.
  final Map<String, GuidanceTier> shown = {};

  /// How many times each lesson has been put on screen — what [offerCount]
  /// answers. Separate from [shown], which is the lesson rather than the
  /// offer.
  final Map<String, int> offers = {};

  @override
  Future<GuidanceLedgerStatus> statusFor(String lessonId) async =>
      statuses[lessonId] ?? GuidanceLedgerStatus.fresh;

  @override
  Future<void> markShown(GuidanceLesson lesson) async {
    statuses[lesson.id] = GuidanceLedgerStatus.shown;
    shown[lesson.id] = lesson.tier;
  }

  @override
  Future<int> offerCount(String lessonId) async => offers[lessonId] ?? 0;

  @override
  Future<int> markOffered(
    GuidanceLesson lesson, {
    required int offerCap,
  }) async {
    final next = (offers[lesson.id] ?? 0) + 1;
    offers[lesson.id] = next;
    if (next >= offerCap) await markShown(lesson);
    return next;
  }

  @override
  Future<void> markRetired(String lessonId) async {
    statuses[lessonId] = GuidanceLedgerStatus.retired;
  }

  @override
  Future<int> shownCount({required GuidanceTier tier}) async =>
      shown.values.where((value) => value == tier).length;

  @override
  Future<void> reset() async {
    statuses.clear();
    shown.clear();
    offers.clear();
  }
}
