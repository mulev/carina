// New. fablum's `TipSurface` is a closed enum carrying five product surfaces,
// so there was nothing to port: these cases are about the budget arithmetic an
// app-declared surface has to get right, not about any particular surface.
import 'package:carina/guidance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('capFor', () {
    test('answers the cap declared for the tier it is asked about', () {
      const surface = GuidanceSurface(
        'reader',
        unconditionalCap: 1,
        earnedCap: 2,
      );

      expect(surface.capFor(GuidanceTier.unconditional), 1);
      expect(surface.capFor(GuidanceTier.earned), 2);
    });

    test('a surface that declares no budget caps both tiers at zero', () {
      const surface = GuidanceSurface('car');

      expect(surface.capFor(GuidanceTier.unconditional), 0);
      expect(surface.capFor(GuidanceTier.earned), 0);
    });
  });

  group('isMuted', () {
    test('a surface with no budget at all is muted', () {
      expect(const GuidanceSurface('car').isMuted, isTrue);
    });

    test('one tier of budget is enough to un-mute a surface', () {
      expect(const GuidanceSurface('reader', earnedCap: 1).isMuted, isFalse);
      expect(
        const GuidanceSurface('player', unconditionalCap: 1).isMuted,
        isFalse,
      );
    });
  });

  group('identity', () {
    test('two instances of one surface compare equal by id', () {
      // An app declares its surfaces as constants, but a rebuild that
      // constructs one inline must still name the same surface — the id is
      // what the ledger's keys and the `[Guidance]` log carry.
      const declared = GuidanceSurface('reader', earnedCap: 2);
      const rebuilt = GuidanceSurface('reader', earnedCap: 2);

      expect(rebuilt, declared);
      expect(rebuilt.hashCode, declared.hashCode);
    });

    test('the budget is not part of the identity', () {
      // A surface whose caps an app tunes between releases is still the same
      // surface: changing a cap must not strand the rows stored under its id.
      expect(
        const GuidanceSurface('reader', earnedCap: 3),
        const GuidanceSurface('reader', earnedCap: 2),
      );
    });

    test('a different id is a different surface', () {
      expect(
        const GuidanceSurface('reader'),
        isNot(const GuidanceSurface('catalog')),
      );
    });
  });

  test('a tier carries the string the ledger stores', () {
    // Spelled out rather than taken from `.name`, so a Dart rename cannot
    // rewrite rows already in a user's store.
    expect(GuidanceTier.unconditional.value, 'unconditional');
    expect(GuidanceTier.earned.value, 'earned');
  });
}
