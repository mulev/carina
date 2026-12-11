// Ported from fablum's
// `test/features/tips/services/tip_progress_tracker_test.dart` (276 lines).
// The donor's three per-field methods are gone, so the assertions move to
// `increment` and `set`. The reset asymmetry is the one that matters and it
// survives intact: an incremented counter is behaviour and is cleared, a set
// counter is state and is kept.
import 'package:carina/guidance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const toc = GuidanceFeature('reader_toc');
  const settings = GuidanceFeature('reader_settings');
  const contextMenu = GuidanceFeature('library_context_menu');

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('a user who has done nothing', () {
    test('reads as zero on every counter and has used no feature', () async {
      final progress = await GuidanceProgressTracker().snapshot();

      expect(progress.counters, isEmpty);
      expect(progress.counter('chapters_read'), 0);
      expect(progress.usedFeatures, isEmpty);
      expect(progress.hasUsed(toc), isFalse);
    });
  });

  group('increment', () {
    test('counts one per call by default', () async {
      final tracker = GuidanceProgressTracker();

      await tracker.increment('chapters_read');
      await tracker.increment('chapters_read');
      await tracker.increment('chapters_read');

      expect((await tracker.snapshot()).counter('chapters_read'), 3);
    });

    test('accumulates the amount it is given', () async {
      final tracker = GuidanceProgressTracker();

      await tracker.increment('reading_seconds', by: 240);
      await tracker.increment('reading_seconds', by: 30);

      expect((await tracker.snapshot()).counter('reading_seconds'), 270);
    });

    test('keeps a fractional amount fractional', () async {
      // The donor rounded to whole seconds because its field was a Duration.
      // Carina stores a num, so what the app counts in is the app's business.
      final tracker = GuidanceProgressTracker();

      await tracker.increment('reading_seconds', by: 1.5);

      expect((await tracker.snapshot()).counter('reading_seconds'), 1.5);
    });

    test('the count survives into the next tracker instance', () async {
      await GuidanceProgressTracker().increment('chapters_read');

      expect(
        (await GuidanceProgressTracker().snapshot()).counter('chapters_read'),
        1,
      );
    });

    test('accumulates across instances, so a restart keeps progress', () async {
      await GuidanceProgressTracker().increment('reading_seconds', by: 360);
      await GuidanceProgressTracker().increment('reading_seconds', by: 300);

      expect(
        (await GuidanceProgressTracker().snapshot()).counter('reading_seconds'),
        660,
      );
    });

    test('counters are kept apart by name', () async {
      final tracker = GuidanceProgressTracker();

      await tracker.increment('chapters_read');
      await tracker.increment('reading_seconds', by: 10);

      final progress = await tracker.snapshot();
      expect(progress.counter('chapters_read'), 1);
      expect(progress.counter('reading_seconds'), 10);
    });
  });

  group('set', () {
    test('holds the value it was last told', () async {
      final tracker = GuidanceProgressTracker();

      await tracker.set('item_count', 7);

      expect((await tracker.snapshot()).counter('item_count'), 7);
    });

    test('follows the number down when it shrinks', () async {
      final tracker = GuidanceProgressTracker();

      await tracker.set('item_count', 7);
      await tracker.set('item_count', 2);

      expect((await tracker.snapshot()).counter('item_count'), 2);
    });

    test('the value survives into the next tracker instance', () async {
      await GuidanceProgressTracker().set('item_count', 9);

      expect(
        (await GuidanceProgressTracker().snapshot()).counter('item_count'),
        9,
      );
    });
  });

  group('recordFeatureUsed', () {
    test('marks only the feature it was given', () async {
      final tracker = GuidanceProgressTracker();

      await tracker.recordFeatureUsed(toc);

      final progress = await tracker.snapshot();
      expect(progress.hasUsed(toc), isTrue);
      expect(progress.hasUsed(settings), isFalse);
      expect(progress.hasUsed(contextMenu), isFalse);
    });

    test('is idempotent — using a feature twice is still one fact', () async {
      final tracker = GuidanceProgressTracker();

      await tracker.recordFeatureUsed(settings);
      await tracker.recordFeatureUsed(settings);

      expect((await tracker.snapshot()).usedFeatures, {settings});
    });

    test('the fact survives into the next tracker instance', () async {
      await GuidanceProgressTracker().recordFeatureUsed(contextMenu);

      expect(
        (await GuidanceProgressTracker().snapshot()).hasUsed(contextMenu),
        isTrue,
      );
    });
  });

  group('featureUsed', () {
    test('holds the feature just recorded', () async {
      final tracker = GuidanceProgressTracker();
      var fired = 0;
      tracker.featureUsed.addListener(() => fired++);

      await tracker.recordFeatureUsed(toc);

      expect(tracker.featureUsed.value, toc);
      expect(fired, 1);
    });

    test('stays null for a use a reset dropped', () async {
      SharedPreferences.setMockInitialValues({
        'carina_guidance_counter_chapters_read': 7,
      });
      final tracker = GuidanceProgressTracker();
      // Warms the singleton, so call order decides who reaches the store
      // first — the shape the reset-window group already relies on.
      await SharedPreferences.getInstance();

      await Future.wait([tracker.reset(), tracker.recordFeatureUsed(settings)]);

      expect((await tracker.snapshot()).usedFeatures, isEmpty);
      // The store refused the fact, so the notifier may not announce it.
      expect(tracker.featureUsed.value, isNull);
    });

    test('is null after a reset', () async {
      final tracker = GuidanceProgressTracker();
      await tracker.recordFeatureUsed(toc);

      await tracker.reset();

      expect(tracker.featureUsed.value, isNull);
    });
  });

  group('reset', () {
    test('clears what was incremented, keeps what was set', () async {
      final tracker = GuidanceProgressTracker();
      await tracker.increment('chapters_read');
      await tracker.increment('reading_seconds', by: 1200);
      await tracker.set('item_count', 9);
      await tracker.recordFeatureUsed(toc);
      // Two features, so a reset that re-armed one of them fails here rather
      // than leaving the other lesson permanently spent.
      await tracker.recordFeatureUsed(settings);

      await tracker.reset();

      final progress = await tracker.snapshot();
      expect(progress.counter('chapters_read'), 0);
      expect(progress.counter('reading_seconds'), 0);
      expect(progress.usedFeatures, isEmpty);
      // Not behaviour: how many items are on the shelf is a fact about the
      // shelf. Forgetting it would report an empty collection and disqualify
      // the lesson that waits for a full one — the opposite of a re-arm.
      expect(progress.counter('item_count'), 9);
    });

    test('leaves preferences that belong to the rest of the app', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
      final tracker = GuidanceProgressTracker();
      await tracker.increment('chapters_read');

      await tracker.reset();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_theme_mode'), 'dark');
    });
  });

  group('the reset window', () {
    test('a feature use recorded inside a reset is not kept', () async {
      SharedPreferences.setMockInitialValues({
        'carina_guidance_counter_chapters_read': 7,
        'carina_guidance_used_reader_toc': true,
      });
      final tracker = GuidanceProgressTracker();
      // Warms the singleton before the interleave: the very first
      // `getInstance()` pays for the store load, and its caller resumes behind
      // everyone who queued on the completer while it was loading. With the
      // instance already up, both calls below hop identically and call order
      // is what decides who reaches the store first.
      await SharedPreferences.getInstance();

      // Reset first: it takes its key list before this write would reach the
      // store, so without the guard the flag lands after the scan and outlives
      // the reset.
      final resetting = tracker.reset();
      final recording = tracker.recordFeatureUsed(settings);
      await Future.wait([resetting, recording]);

      expect((await tracker.snapshot()).usedFeatures, isEmpty);
    });

    test('a feature use recorded after a reset is kept', () async {
      final tracker = GuidanceProgressTracker();
      await tracker.reset();

      await tracker.recordFeatureUsed(toc);

      expect((await tracker.snapshot()).usedFeatures, {toc});
    });

    test('two overlapping resets leave the window closed', () async {
      final tracker = GuidanceProgressTracker();

      await Future.wait([tracker.reset(), tracker.reset()]);
      await tracker.recordFeatureUsed(toc);

      expect((await tracker.snapshot()).usedFeatures, {toc});
    });
  });

  // The adoption case, measured on fablum: counters, state and used-flags
  // under the app's own prefixes — and the used-flags nest inside the counter
  // prefix (`tip_progress_used_` inside `tip_progress_`), which is the shape
  // a real store arrives in.
  group('prefixes an app already ships', () {
    GuidanceProgressTracker legacy() => GuidanceProgressTracker(
      counterPrefix: 'tip_progress_',
      statePrefix: 'tip_state_',
      usedPrefix: 'tip_progress_used_',
    );

    test('reads progress recorded before carina was wired in', () async {
      SharedPreferences.setMockInitialValues({
        'tip_progress_chapters_read': 3,
        'tip_state_book_count': 12,
        'tip_progress_used_reader_toc': true,
      });

      final progress = await legacy().snapshot();

      expect(progress.counter('chapters_read'), 3);
      expect(progress.counter('book_count'), 12);
      expect(progress.hasUsed(toc), isTrue);
    });

    test('keeps writing the keys the app already reads', () async {
      final tracker = legacy();

      await tracker.increment('chapters_read');
      await tracker.set('book_count', 4);
      await tracker.recordFeatureUsed(toc);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('tip_progress_chapters_read'), 1);
      expect(prefs.getInt('tip_state_book_count'), 4);
      expect(prefs.getBool('tip_progress_used_reader_toc'), isTrue);
      expect(prefs.get('carina_guidance_counter_chapters_read'), isNull);
    });

    test(
      'a re-arm clears the app-prefixed behaviour and keeps state',
      () async {
        final tracker = legacy();
        await tracker.increment('chapters_read');
        await tracker.set('book_count', 4);
        await tracker.recordFeatureUsed(toc);

        await tracker.reset();

        final progress = await tracker.snapshot();
        expect(progress.counter('chapters_read'), 0);
        expect(progress.counter('book_count'), 4);
        expect(progress.hasUsed(toc), isFalse);
      },
    );
  });

  // fablum's 2.x releases filed the shelf size beside the counters, under
  // `tip_progress_book_count`. Carina keys state off a prefix, and that one
  // cannot nest inside the counter prefix — so the key is named outright.
  group('a state key an app already named', () {
    GuidanceProgressTracker legacy() => GuidanceProgressTracker(
      counterPrefix: 'tip_progress_',
      statePrefix: 'tip_state_',
      usedPrefix: 'tip_progress_used_',
      stateKeys: const {'book_count': 'tip_progress_book_count'},
    );

    test('reads the value the app already stored there', () async {
      SharedPreferences.setMockInitialValues({'tip_progress_book_count': 12});

      expect((await legacy().snapshot()).counter('book_count'), 12);
    });

    test('writes back to that key and not under the state prefix', () async {
      await legacy().set('book_count', 4);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('tip_progress_book_count'), 4);
      expect(prefs.get('tip_state_book_count'), isNull);
    });

    test('a re-arm keeps it, inside the counter prefix or not', () async {
      final tracker = legacy();
      await tracker.increment('chapters_read');
      await tracker.set('book_count', 4);

      await tracker.reset();

      final progress = await tracker.snapshot();
      expect(progress.counter('chapters_read'), 0);
      expect(progress.counter('book_count'), 4);
    });
  });
}
