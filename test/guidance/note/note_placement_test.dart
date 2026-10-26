import 'package:carina/src/guidance/note/note_placement.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const phone = Size(390, 844);
  const note = Size(200, 60);

  NotePlacement placement({
    EdgeInsets obstructions = EdgeInsets.zero,
    double left = 100,
    double anchorY = 400,
    NoteAnchor anchor = NoteAnchor.below,
    double maxChildWidth = 280,
  }) => NotePlacement(
    screen: phone,
    obstructions: obstructions,
    maxChildWidth: maxChildWidth,
    left: left,
    anchorY: anchorY,
    anchor: anchor,
  );

  group('NotePlacement — anchors', () {
    test('drops a note below its anchor, clear of it', () {
      expect(
        placement().getPositionForChild(phone, note),
        const Offset(100, 408),
      );
    });

    test('lifts a note above its anchor, clear of it', () {
      expect(
        placement(anchor: NoteAnchor.above).getPositionForChild(phone, note),
        const Offset(100, 332),
      );
    });
  });

  group('NotePlacement — the clamp', () {
    test('pulls a note back above a bottom obstruction', () {
      // 844 − 200 = 644 is the floor; a 60pt note may start no lower than 584.
      final position = placement(
        anchorY: 800,
        obstructions: const EdgeInsets.only(bottom: 200),
      ).getPositionForChild(phone, note);

      expect(position.dy, 584);
    });

    test('pulls a note inside the left and right obstructions', () {
      const obstructions = EdgeInsets.only(left: 120, right: 40);

      expect(
        placement(
          left: 0,
          obstructions: obstructions,
        ).getPositionForChild(phone, note).dx,
        120,
      );
      expect(
        placement(
          left: 380,
          obstructions: obstructions,
        ).getPositionForChild(phone, note).dx,
        150, // 390 − 40 − 200
      );
    });

    test('gives the low bound when the range has collapsed', () {
      // A note wider than the space left between the obstructions: there is no
      // position that satisfies both bounds, and the leading edge wins.
      final position = placement(
        left: 300,
        obstructions: const EdgeInsets.symmetric(horizontal: 150),
      ).getPositionForChild(phone, const Size(300, 60));

      expect(position.dx, 150);
    });

    test('never lets a note start above the top obstruction', () {
      final position = placement(
        anchorY: 0,
        anchor: NoteAnchor.above,
        obstructions: const EdgeInsets.only(top: 60),
      ).getPositionForChild(phone, note);

      expect(position.dy, 60);
    });
  });

  group('NotePlacement — constraints', () {
    test('offers the width it was given and the height that is left', () {
      final constraints = placement(
        maxChildWidth: 176,
        obstructions: const EdgeInsets.only(top: 44, bottom: 62),
      ).getConstraintsForChild(const BoxConstraints.tightFor(width: 390));

      expect(constraints.maxWidth, 176);
      expect(constraints.maxHeight, 738); // 844 − 62 − 44
    });

    test('never offers a negative box', () {
      final constraints = placement(
        maxChildWidth: -10,
        obstructions: const EdgeInsets.only(bottom: 900),
      ).getConstraintsForChild(const BoxConstraints());

      expect(constraints.maxWidth, 0);
      expect(constraints.maxHeight, 0);
    });
  });

  group('NotePlacement — relayout', () {
    test('relayouts when anything it reads changes', () {
      final base = placement();

      expect(base.shouldRelayout(placement()), isFalse);
      expect(base.shouldRelayout(placement(left: 101)), isTrue);
      expect(base.shouldRelayout(placement(anchorY: 401)), isTrue);
      expect(base.shouldRelayout(placement(maxChildWidth: 281)), isTrue);
      expect(base.shouldRelayout(placement(anchor: NoteAnchor.above)), isTrue);
      expect(
        base.shouldRelayout(
          placement(obstructions: const EdgeInsets.only(bottom: 1)),
        ),
        isTrue,
      );
      expect(
        base.shouldRelayout(
          const NotePlacement(
            screen: Size(390, 845),
            obstructions: EdgeInsets.zero,
            maxChildWidth: 280,
            left: 100,
            anchorY: 400,
            anchor: NoteAnchor.below,
          ),
        ),
        isTrue,
      );
    });
  });
}
