import 'package:flutter/foundation.dart';

import '../observability/analytics_service.dart';
import '../utils/carina_logger.dart';
import 'guidance_context.dart';
import 'guidance_ledger.dart';
import 'guidance_lesson.dart';
import 'guidance_progress_tracker.dart';
import 'guidance_surface.dart';

/// Decides whether a candidate lesson may be taught right now.
///
/// Every collaborator arrives through the constructor, so the whole decision
/// matrix is exercisable without pumping a widget or resetting a static. The
/// engine knows nothing about what an app teaches: the catalog, the budgets
/// and the reasons not to teach are all handed in.
///
/// An app registers one of these with `CarinaRegistry` so the subsystem stays
/// opt-in.
class GuidanceEngine {
  /// An engine over [ledger] and [tracker], answering from [catalog].
  GuidanceEngine({
    required this.ledger,
    required this.tracker,
    required this.catalog,
    required this.earnedBudget,
    this.inhibitors = const [],
    this.offerCap = maxOffers,
    this.analytics,
  });

  /// How many times one lesson may be offered when an app names no cap.
  ///
  /// Named rather than written into the default, so a test or a screen can
  /// say "the cap" without re-stating the number carina chose.
  static const int maxOffers = 2;

  /// What has already been taught.
  final GuidanceLedger ledger;

  /// What the user has already done.
  ///
  /// Held here rather than passed per ask, because a screen cannot be
  /// expected to know what the lesson it has not been offered yet would want
  /// to count.
  final GuidanceProgressTracker tracker;

  /// Every lesson this app can teach, in the order it prefers them.
  final List<GuidanceLesson> catalog;

  /// How many earned lessons a user may ever be shown, across every surface.
  ///
  /// Required rather than defaulted: it is one per thing the app thinks is
  /// worth learning, and a budget below the app's earned-lesson count is an
  /// entry that can never fire. Carina has no opinion on the number.
  final int earnedBudget;

  /// App-level reasons not to teach — audio playing, a call in progress.
  final List<GuidanceInhibitor> inhibitors;

  /// How many times one lesson may be offered before it is spent whatever
  /// the user did with it.
  ///
  /// Carina's own affordance rule, not product policy: the engine answers
  /// with the first fresh lesson its surface allows, in catalog order, so
  /// without a cap an always-dismissed unconditional lesson would be that
  /// answer on every ask and would starve the earned lessons behind it.
  final int offerCap;

  /// The analytics slot, or null when the app installed no backend.
  final AnalyticsService? analytics;

  final _rearmed = _RearmNotifier();

  /// How many "show guidance again" runs are still erasing the stores.
  ///
  /// A lesson recorded inside one is a lesson the run is about to withdraw:
  /// [rearmed] tells every mounted host to take its presentation down, so
  /// keeping the record would leave the user with a lesson that is neither on
  /// screen nor offerable again.
  ///
  /// A count rather than a flag, because the action that triggers it runs
  /// without navigating and can be invoked twice.
  int _resetsInFlight = 0;

  /// Fires once a re-arm has landed, so a host already on screen can ask
  /// again instead of waiting for the next launch.
  Listenable get rearmed => _rearmed;

  /// The lesson that may be taught on [surface] right now, or null.
  ///
  /// Pure — asking does not consume the lesson. The caller confirms with
  /// [markShown] once it is actually on screen. A refusal names its reason in
  /// the `[Guidance]` log, so a lesson whose trigger never fires is visible
  /// to a tester instead of silently absent.
  Future<GuidanceLesson?> candidateFor(
    GuidanceSurface surface, {
    required GuidanceContext context,
  }) async {
    final progress = await tracker.snapshot();
    // Skipped silently, exactly like a trigger returning false: no refusal
    // line and no reason. A user who found the control on their own is not
    // refusing the lesson, they made it unnecessary.
    //
    // Here rather than in [reasonToRefuse] for two reasons: that resolver
    // runs on the one lesson whose turn it is, so a refusal there would spend
    // the surface's whole turn, and it is async where a set lookup is not.
    //
    // `usedFeatures.contains` rather than `progress.hasUsed`, which takes a
    // non-nullable feature: a lesson that teaches nothing is never in the
    // set, so null answers false with no guard.
    final triggered = <GuidanceLesson>[];
    for (final lesson in catalog) {
      if (lesson.surface != surface) continue;
      if (progress.usedFeatures.contains(lesson.teaches)) {
        _diag('${lesson.id} skipped: ${lesson.teaches?.value} already used');
        continue;
      }
      if (!lesson.trigger(context, progress)) {
        _diag('${lesson.id} not earned yet');
        continue;
      }
      triggered.add(lesson);
    }
    if (triggered.isEmpty) return null;

    final statuses = <GuidanceLesson, GuidanceLedgerStatus>{
      for (final lesson in triggered) lesson: await ledger.statusFor(lesson.id),
    };
    final fresh = triggered.where(
      (lesson) => statuses[lesson] == GuidanceLedgerStatus.fresh,
    );
    // A closed row refuses before the live matrix does, and the resolver says
    // so: `triggered.first` is the lesson whose turn it is when nothing is
    // fresh.
    final lesson = fresh.isEmpty ? triggered.first : fresh.first;
    final refusal = await reasonToRefuse(
      lesson,
      context,
      status: statuses[lesson]!,
    );
    if (refusal == null) {
      _diag('${lesson.id} offered on ${surface.id}');
      return lesson;
    }
    // Never deduped: "refused thirty times as audio_playing" and "refused
    // once" are different stories, and the console is where that is read.
    _diag('${lesson.id} refused: ${refusal.reason}');
    return null;
  }

  /// Confirms [lesson] reached the screen and counts the offer.
  ///
  /// An offer is not the lesson: [markTaught] and [markCompleted] close it,
  /// unless this offer is the last one [offerCap] allows, in which case the
  /// ledger spends the lesson here however the user ends up treating it.
  ///
  /// Returns whether the record stuck. False means a re-arm withdrew the
  /// presentation, and the caller must not bank a lesson for it: the ledger
  /// never counted it as offered.
  ///
  /// Records nothing at all while a re-arm is open. The lesson was chosen
  /// against a ledger that is being erased and the re-arm is about to take it
  /// off the screen, so counting it would disqualify a lesson the user never
  /// read.
  Future<bool> markShown(GuidanceLesson lesson) async {
    if (_resetsInFlight > 0) return false;
    await ledger.markOffered(lesson, offerCap: offerCap);
    // The store decides whether the offer stuck. A re-arm that raced this
    // write removed the row — a write called before a reset reaches the store
    // first, see [GuidanceLedger] — and the caller has to be told. Asked
    // rather than inferred from a counter: a re-arm that throws halfway
    // erases some of the ledger and none of the rest, and only the store
    // knows which side of that this row landed on.
    final recorded = await ledger.offerCount(lesson.id) > 0;
    if (recorded) await _emit('guidance_offered', lesson);
    return recorded;
  }

  /// The user closed the presentation on purpose. Spends the lesson.
  ///
  /// Records nothing inside a re-arm, for the reason [markShown] gives. Needs
  /// no re-read afterwards either — a reset that removes its row simply gives
  /// the lesson back, which is what the re-arm is for.
  Future<void> markTaught(GuidanceLesson lesson) async {
    if (_resetsInFlight > 0) return;
    await ledger.markShown(lesson);
    await _emit('guidance_dismissed', lesson);
  }

  /// The user did the thing the lesson was explaining. Spends the lesson.
  ///
  /// The same ledger write as [markTaught]: the two exits differ in what the
  /// user did to reach them, not in what the store keeps.
  Future<void> markCompleted(GuidanceLesson lesson) async {
    if (_resetsInFlight > 0) return;
    await ledger.markShown(lesson);
    await _emit('guidance_completed', lesson);
  }

  /// Re-arms every lesson: forgets what has been taught, forgets the
  /// behaviour that disqualified the earned ones, and tells the screens that
  /// are already up.
  ///
  /// All three, because any one left behind makes "show guidance again" a
  /// lie — a user who used a control once would never see its lesson again,
  /// and a user who asked after a lesson had already appeared would have to
  /// relaunch to see anything.
  Future<void> showGuidanceAgain() async {
    // Bumped before the first await, so a [markShown] arriving anywhere
    // inside this run sees the window open.
    _resetsInFlight++;
    try {
      await ledger.reset();
      await tracker.reset();
    } finally {
      _resetsInFlight--;
    }
    // Last, and with no await between the decrement and this line, so the
    // window closes and the hosts are told in the same turn: a host re-asks
    // the instant this fires, and that ask must be allowed to record what it
    // shows.
    _rearmed.notifyRearmed();
  }

  /// Why [lesson] may not be taught, or null when nothing refuses it.
  ///
  /// [status] is the lesson's ledger row. A closed row refuses first,
  /// whatever the live matrix would say.
  ///
  /// A muted surface leads the live checks, ahead of the matrix order: its
  /// budget is zero, so a later `surface_cap` would mask a prohibition that
  /// exists for a different reason entirely.
  @visibleForTesting
  Future<GuidanceRefusal?> reasonToRefuse(
    GuidanceLesson lesson,
    GuidanceContext context, {
    GuidanceLedgerStatus status = GuidanceLedgerStatus.fresh,
  }) async {
    if (status == GuidanceLedgerStatus.retired) return GuidanceRefusal.retired;
    if (status == GuidanceLedgerStatus.shown) {
      return GuidanceRefusal.alreadyShown;
    }
    if (lesson.surface.isMuted) return GuidanceRefusal.surfaceMuted;
    if (await _surfaceBudgetSpent(lesson)) return GuidanceRefusal.surfaceCap;
    for (final inhibitor in [...inhibitors, ...context.inhibitors]) {
      if (inhibitor.isActive) return GuidanceRefusal.from(inhibitor);
    }
    if (lesson.tier == GuidanceTier.earned &&
        await ledger.shownCount(tier: GuidanceTier.earned) >= earnedBudget) {
      return GuidanceRefusal.globalCap;
    }
    return null;
  }

  /// Whether [lesson]'s surface has already shown as many lessons of its tier
  /// as it is allowed to.
  Future<bool> _surfaceBudgetSpent(GuidanceLesson lesson) async {
    var shown = 0;
    for (final peer in catalog) {
      if (peer.surface != lesson.surface || peer.tier != lesson.tier) continue;
      if (await ledger.statusFor(peer.id) == GuidanceLedgerStatus.shown) {
        shown++;
      }
    }
    return shown >= lesson.surface.capFor(lesson.tier);
  }

  /// Reports one fact about a lesson, with no copy in it: a sentence is app
  /// content and may carry a title the user typed.
  Future<void> _emit(String event, GuidanceLesson lesson) async {
    final analytics = this.analytics;
    if (analytics == null) return;
    await analytics.logEvent(
      event,
      parameters: {
        'lesson_id': lesson.id,
        'surface': lesson.surface.id,
        'tier': lesson.tier.value,
      },
    );
  }

  /// Writes one `[Guidance]` line, in a debug build only.
  ///
  /// These sit on the re-ask path, which runs on every tick of whatever an
  /// earned lesson waits for, and a logger that filters by level rather than
  /// by build mode would print them on a release device.
  void _diag(String message) {
    if (kDebugMode) CarinaLogger.debug(message, channel: 'Guidance');
  }
}

/// Why a lesson may not be taught right now, in the words the `[Guidance]`
/// debug line prints.
///
/// Carina names the five refusals it can reach on its own; everything else
/// is an app's [GuidanceInhibitor] speaking through [GuidanceRefusal.from].
class GuidanceRefusal {
  /// A refusal printed as [reason].
  const GuidanceRefusal(this.reason);

  /// The refusal an active [inhibitor] produces, carrying its own word for
  /// itself.
  factory GuidanceRefusal.from(GuidanceInhibitor inhibitor) =>
      GuidanceRefusal(inhibitor.reason);

  /// This build already taught the lesson.
  static const alreadyShown = GuidanceRefusal('already_shown');

  /// A migration retired it: something before carina already taught it.
  static const retired = GuidanceRefusal('retired_by_migration');

  /// The surface may never teach — see [GuidanceSurface.isMuted].
  static const surfaceMuted = GuidanceRefusal('surface_muted');

  /// The surface has spent its budget for this lesson's tier.
  static const surfaceCap = GuidanceRefusal('surface_cap');

  /// The app's lifetime earned budget is spent.
  static const globalCap = GuidanceRefusal('global_cap');

  /// What the log prints.
  final String reason;

  @override
  bool operator ==(Object other) =>
      other is GuidanceRefusal && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'GuidanceRefusal($reason)';
}

/// A [ChangeNotifier] whose notification can be fired from outside.
///
/// Private: one caller, and nothing outside this file ever needs to fire it.
/// In fablum it is its own file with one caller and no test of its own.
class _RearmNotifier extends ChangeNotifier {
  void notifyRearmed() => notifyListeners();
}
