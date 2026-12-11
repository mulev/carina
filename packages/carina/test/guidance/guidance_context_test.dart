// New. `TipContext`'s four reader-shaped fields became three generic ones plus
// the inhibitor seam, so the donor had nothing to port here.
import 'package:carina/guidance.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_guidance_inhibitor.dart';

void main() {
  group('signal', () {
    test('an unknown name reads zero', () {
      expect(const GuidanceContext().signal('saved_catalogs'), 0);
    });

    test('a declared name reads what the call site put there', () {
      const context = GuidanceContext(signals: {'saved_catalogs': 2});

      expect(context.signal('saved_catalogs'), 2);
    });
  });

  group('defaults', () {
    test(
      'a call site that declares nothing is visible and inhibits nothing',
      () {
        // Visible by default is the safe direction for the anchor the engine
        // cannot see; the session clock starts at zero so every surface with no
        // clock of its own is unaffected.
        const context = GuidanceContext();

        expect(context.anchorVisible, isTrue);
        expect(context.sessionTime, Duration.zero);
        expect(context.inhibitors, isEmpty);
        expect(context.signals, isEmpty);
      },
    );
  });

  group('inhibitors', () {
    test('carries the call site\'s own reasons not to teach', () {
      final speaking = FakeGuidanceInhibitor('tts_playing')..isActive = true;
      final context = GuidanceContext(inhibitors: [speaking]);

      expect(context.inhibitors.single.reason, 'tts_playing');
      expect(context.inhibitors.single.isActive, isTrue);
    });

    test('an inhibitor answers live, not at construction', () {
      // A controller bound to a screen flips while the context value stays
      // the same object — which is the whole reason this is an interface
      // rather than a bool.
      final speaking = FakeGuidanceInhibitor('tts_playing');
      final context = GuidanceContext(inhibitors: [speaking]);

      expect(context.inhibitors.single.isActive, isFalse);

      speaking.isActive = true;

      expect(context.inhibitors.single.isActive, isTrue);
    });
  });
}
