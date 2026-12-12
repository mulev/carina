// Ported from fablum's `test/features/tips/services/tip_ledger_test.dart`
// (365 lines). What did not come with it: the `seedFromRetiredTour` group and
// the `_newSince2x` drift guard, which assert fablum's own 2.x flag names —
// carina exposes `markRetired` and nothing else, and an app's migration is
// registered with Phase 13's runner. Everything else ports with vocabulary
// only.
import 'package:carina/guidance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const reader = GuidanceSurface('reader', unconditionalCap: 1, earnedCap: 2);

  GuidanceLesson lessonWith({
    required String id,
    GuidanceTier tier = GuidanceTier.unconditional,
  }) => GuidanceLesson(
    id: id,
    surface: reader,
    tier: tier,
    copy: (context) => 'copy',
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('statusFor', () {
    test('an unknown lesson is fresh', () async {
      final ledger = GuidanceLedger();

      expect(await ledger.statusFor('lesson_x'), GuidanceLedgerStatus.fresh);
    });

    test('markShown closes the lesson as shown', () async {
      final ledger = GuidanceLedger();

      await ledger.markShown(lessonWith(id: 'lesson_x'));

      expect(await ledger.statusFor('lesson_x'), GuidanceLedgerStatus.shown);
    });

    test('markRetired closes the lesson as retired', () async {
      final ledger = GuidanceLedger();

      await ledger.markRetired('lesson_x');

      expect(await ledger.statusFor('lesson_x'), GuidanceLedgerStatus.retired);
    });

    test('retired wins when both prefixes are somehow set', () async {
      final ledger = GuidanceLedger();

      await ledger.markShown(lessonWith(id: 'lesson_x'));
      await ledger.markRetired('lesson_x');

      expect(await ledger.statusFor('lesson_x'), GuidanceLedgerStatus.retired);
    });

    test('a status survives into the next ledger instance', () async {
      await GuidanceLedger().markShown(lessonWith(id: 'lesson_x'));

      expect(
        await GuidanceLedger().statusFor('lesson_x'),
        GuidanceLedgerStatus.shown,
      );
    });
  });

  group('shownCount', () {
    test('counts only the requested tier', () async {
      final ledger = GuidanceLedger();

      await ledger.markShown(
        lessonWith(id: 'lesson_a', tier: GuidanceTier.earned),
      );
      await ledger.markShown(
        lessonWith(id: 'lesson_b', tier: GuidanceTier.earned),
      );
      await ledger.markShown(lessonWith(id: 'lesson_c'));

      expect(await ledger.shownCount(tier: GuidanceTier.earned), 2);
      expect(await ledger.shownCount(tier: GuidanceTier.unconditional), 1);
    });

    test('a retired lesson is never counted', () async {
      final ledger = GuidanceLedger();

      await ledger.markRetired('lesson_a');

      expect(await ledger.shownCount(tier: GuidanceTier.earned), 0);
    });
  });

  group('offers', () {
    test('an unknown lesson has never been offered', () async {
      final ledger = GuidanceLedger();

      expect(await ledger.offerCount('lesson_x'), 0);
    });

    test('markOffered answers how many offers the lesson has had', () async {
      final ledger = GuidanceLedger();
      final lesson = lessonWith(id: 'lesson_x');

      expect(await ledger.markOffered(lesson, offerCap: 2), 1);
      expect(await ledger.markOffered(lesson, offerCap: 2), 2);
      expect(await ledger.offerCount('lesson_x'), 2);
    });

    test('an offer below the cap leaves the lesson fresh', () async {
      final ledger = GuidanceLedger();

      await ledger.markOffered(lessonWith(id: 'lesson_x'), offerCap: 2);

      expect(await ledger.statusFor('lesson_x'), GuidanceLedgerStatus.fresh);
    });

    test('the offer at the cap closes the lesson, tier and all', () async {
      final ledger = GuidanceLedger();
      final lesson = lessonWith(id: 'lesson_x', tier: GuidanceTier.earned);

      await ledger.markOffered(lesson, offerCap: 2);
      await ledger.markOffered(lesson, offerCap: 2);

      expect(await ledger.statusFor('lesson_x'), GuidanceLedgerStatus.shown);
      // Through shownCount rather than the status alone: the tier is the row's
      // value, and a row written without it would still read as shown while
      // costing the earned budget nothing.
      expect(await ledger.shownCount(tier: GuidanceTier.earned), 1);
    });

    test('an offer count survives into the next ledger instance', () async {
      await GuidanceLedger().markOffered(
        lessonWith(id: 'lesson_x'),
        offerCap: 2,
      );

      expect(await GuidanceLedger().offerCount('lesson_x'), 1);
    });

    test('reset clears the offer prefix too', () async {
      final ledger = GuidanceLedger();
      await ledger.markOffered(lessonWith(id: 'lesson_x'), offerCap: 2);

      await ledger.reset();

      expect(await ledger.offerCount('lesson_x'), 0);
    });
  });

  group('reset', () {
    test('clears both the shown and the retired prefixes', () async {
      final ledger = GuidanceLedger();
      await ledger.markShown(lessonWith(id: 'lesson_a'));
      await ledger.markRetired('lesson_b');

      await ledger.reset();

      expect(await ledger.statusFor('lesson_a'), GuidanceLedgerStatus.fresh);
      expect(await ledger.statusFor('lesson_b'), GuidanceLedgerStatus.fresh);
      expect(await ledger.shownCount(tier: GuidanceTier.unconditional), 0);
    });

    test('leaves unrelated preferences alone', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
      final ledger = GuidanceLedger();
      await ledger.markShown(lessonWith(id: 'lesson_a'));

      await ledger.reset();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_theme_mode'), 'dark');
    });
  });

  group('call order against a reset', () {
    test('a write called before a reset does not survive it', () async {
      final ledger = GuidanceLedger();
      // Warms the store, so what follows is decided by call order rather than
      // by who paid for the cold load.
      await ledger.markShown(lessonWith(id: 'lesson_a'));

      final writing = ledger.markShown(lessonWith(id: 'lesson_b'));
      final resetting = ledger.reset();
      await Future.wait([writing, resetting]);

      expect(await ledger.statusFor('lesson_b'), GuidanceLedgerStatus.fresh);
    });

    test('a write called after a reset lands after it', () async {
      final ledger = GuidanceLedger();
      await ledger.markShown(lessonWith(id: 'lesson_a'));

      final resetting = ledger.reset();
      final writing = ledger.markShown(lessonWith(id: 'lesson_b'));
      await Future.wait([resetting, writing]);

      // The ledger keeps call order and nothing more. Refusing this write is
      // the engine's job, and it does it with the re-arm window, not the
      // store.
      expect(await ledger.statusFor('lesson_b'), GuidanceLedgerStatus.shown);
    });

    test('an offer called before a reset does not survive it', () async {
      final ledger = GuidanceLedger();
      final lesson = lessonWith(id: 'lesson_b');
      // One offer already banked, so the write below is the one at the cap:
      // it touches both prefixes, and the reset has to take both away.
      await ledger.markOffered(lesson, offerCap: 2);

      final writing = ledger.markOffered(lesson, offerCap: 2);
      final resetting = ledger.reset();
      await Future.wait([writing, resetting]);

      expect(await ledger.offerCount('lesson_b'), 0);
      expect(await ledger.statusFor('lesson_b'), GuidanceLedgerStatus.fresh);
    });
  });

  // The adoption case, measured on fablum: the app's own tip engine wrote
  // three prefixes of its own, and a ledger that cannot read them teaches
  // every lesson a second time at upgrade.
  group('prefixes an app already ships', () {
    GuidanceLedger legacy() => GuidanceLedger(
      offeredPrefix: 'tip_offered_',
      shownPrefix: 'tip_shown_',
      retiredPrefix: 'tip_retired_',
    );

    test('reads a ledger written before carina was wired in', () async {
      SharedPreferences.setMockInitialValues({
        'tip_shown_lesson_a': 'unconditional',
        'tip_retired_lesson_b': true,
        'tip_offered_lesson_c': 2,
      });
      final ledger = legacy();

      expect(await ledger.statusFor('lesson_a'), GuidanceLedgerStatus.shown);
      expect(await ledger.statusFor('lesson_b'), GuidanceLedgerStatus.retired);
      expect(await ledger.offerCount('lesson_c'), 2);
      expect(await ledger.shownCount(tier: GuidanceTier.unconditional), 1);
    });

    test('keeps writing the prefixes the app already reads', () async {
      final ledger = legacy();

      await ledger.markShown(lessonWith(id: 'lesson_a'));
      await ledger.markOffered(lessonWith(id: 'lesson_c'), offerCap: 3);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('tip_shown_lesson_a'), 'unconditional');
      expect(prefs.getInt('tip_offered_lesson_c'), 1);
      expect(prefs.getString('carina_guidance_shown_lesson_a'), isNull);
    });
  });
}
