import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const screen = Size(800, 600);
  const card = Size(224, 300);
  const margin = CarinaSpacing.sm;

  Offset placeFor(Rect button, {Size child = card}) => CarinaAnchoredMenuLayout(
    buttonPosition: button,
  ).getPositionForChild(screen, child);

  group('clampToBounds', () {
    test('keeps a value inside a normal range', () {
      expect(clampToBounds(50, 8, 100), 50);
      expect(clampToBounds(-20, 8, 100), 8);
      expect(clampToBounds(200, 8, 100), 100);
    });

    test('returns the low bound when the range has collapsed', () {
      // A screen narrower than the card leaves nothing to choose between.
      expect(clampToBounds(50, 8, -40), 8);
    });
  });

  group('CarinaAnchoredMenuLayout.getPositionForChild', () {
    test('right-aligns the card to the button when there is room', () {
      const button = Rect.fromLTWH(740, 60, 44, 44);

      final offset = placeFor(button);

      expect(offset.dx + card.width, button.right);
      expect(offset.dy, button.bottom + CarinaSpacing.xs);
    });

    test('clamps a card wider than the space left of the button', () {
      const button = Rect.fromLTWH(16, 60, 44, 44);

      // Trailing-aligned without a clamp this is -164: 60 - 224.
      expect(placeFor(button).dx, margin);
    });

    test('flips the card above a button low on the screen', () {
      const button = Rect.fromLTWH(740, 540, 44, 44);

      final offset = placeFor(button);

      expect(offset.dy + card.height, button.top - CarinaSpacing.xs);
    });

    test('clamps when the screen fits the card neither below nor above', () {
      const button = Rect.fromLTWH(740, 300, 44, 44);
      const tall = Size(224, 560);

      final offset = placeFor(button, child: tall);

      expect(offset.dy, margin);
    });
  });

  group('CarinaAnchoredMenuLayout.getConstraintsForChild', () {
    test('keeps the edge margin on both axes', () {
      const layout = CarinaAnchoredMenuLayout(
        buttonPosition: Rect.fromLTWH(740, 60, 44, 44),
      );

      final constraints = layout.getConstraintsForChild(
        const BoxConstraints.tightFor(width: 800, height: 600),
      );

      expect(constraints.maxWidth, 800 - margin * 2);
      expect(constraints.maxHeight, 600 - margin * 2);
      expect(constraints.minWidth, 0); // loose: the card still sizes itself
    });

    test('never hands the card a negative bound', () {
      const layout = CarinaAnchoredMenuLayout(
        buttonPosition: Rect.fromLTWH(0, 0, 10, 10),
      );

      final constraints = layout.getConstraintsForChild(
        const BoxConstraints.tightFor(width: 4, height: 4),
      );

      expect(constraints.maxWidth, 0);
      expect(constraints.maxHeight, 0);
    });
  });

  test('relayouts only when the anchor moves', () {
    const layout = CarinaAnchoredMenuLayout(
      buttonPosition: Rect.fromLTWH(740, 60, 44, 44),
    );

    expect(
      layout.shouldRelayout(
        const CarinaAnchoredMenuLayout(
          buttonPosition: Rect.fromLTWH(740, 60, 44, 44),
        ),
      ),
      isFalse,
    );
    expect(
      layout.shouldRelayout(
        const CarinaAnchoredMenuLayout(
          buttonPosition: Rect.fromLTWH(0, 60, 44, 44),
        ),
      ),
      isTrue,
    );
  });
}
