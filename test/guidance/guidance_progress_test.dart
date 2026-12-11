// New. The donor's `TipProgress` has three typed fields and `TipFeature` is a
// closed enum, so what is asserted here — an unknown counter reading zero, a
// feature comparing by its stored string — only exists in carina.
import 'package:carina/guidance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('counter', () {
    test('an unknown name reads zero rather than throwing', () {
      // A trigger answers synchronously while the engine is deciding, so a
      // counter the app has not written yet has to read as "nothing yet".
      expect(const GuidanceProgress().counter('chapters_read'), 0);
    });

    test('a written name reads what was written', () {
      const progress = GuidanceProgress(counters: {'chapters_read': 3});

      expect(progress.counter('chapters_read'), 3);
    });
  });

  group('hasUsed', () {
    test('answers from the set it was given', () {
      // Not const: a class with a custom `==` has no primitive equality, so
      // Dart refuses it as an element of a const set.
      final progress = GuidanceProgress(
        usedFeatures: {const GuidanceFeature('reader_toc')},
      );

      expect(progress.hasUsed(const GuidanceFeature('reader_toc')), isTrue);
      expect(
        progress.hasUsed(const GuidanceFeature('reader_settings')),
        isFalse,
      );
    });

    test('a user who has done nothing has used nothing', () {
      expect(
        const GuidanceProgress().hasUsed(const GuidanceFeature('reader_toc')),
        isFalse,
      );
    });
  });

  group('GuidanceFeature', () {
    test('compares by the stored string, not by identity', () {
      // The property the donor's `value` field exists to hold: a rename of the
      // app's Dart symbol must not silently re-arm a lesson the user
      // disqualified.
      expect(
        const GuidanceFeature('reader_toc'),
        const GuidanceFeature('reader_toc'),
      );
      expect(
        const GuidanceFeature('reader_toc').hashCode,
        const GuidanceFeature('reader_toc').hashCode,
      );
    });

    test('a different string is a different feature', () {
      expect(
        const GuidanceFeature('reader_toc'),
        isNot(const GuidanceFeature('reader_settings')),
      );
    });

    test('two readings of one feature land in one set entry', () {
      // Built from a list: the analyzer rejects a set literal whose elements
      // are equal, and two equal readings is exactly the case under test.
      const readings = [
        GuidanceFeature('reader_toc'),
        GuidanceFeature('reader_toc'),
      ];

      expect(readings.toSet(), hasLength(1));
    });
  });
}
