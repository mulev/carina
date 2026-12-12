// The facet's value object. `isTablet` ports from fablum's
// `core/utils/device_type.dart`, which carina does not keep as a standalone
// util: it had one caller and its 600 is a breakpoint, so it lives here with
// the rest of them.
import 'package:carina/layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const defaults = CarinaBreakpoints();

  /// Doubles that come out of a multiply-and-divide; the assertions are exact
  /// figures, so the tolerance only absorbs the last bit of the division.
  Matcher isPoints(double value) => moreOrLessEquals(value, epsilon: 1e-9);

  group('isTablet', () {
    test('a shortest side of 599 is not a tablet', () {
      expect(defaults.isTablet(const Size(599, 900)), isFalse);
    });

    test('a shortest side of 599 sideways is not a tablet either', () {
      expect(defaults.isTablet(const Size(900, 599)), isFalse);
    });

    test('exactly 600 is a tablet', () {
      expect(defaults.isTablet(const Size(600, 900)), isTrue);
    });

    test('more than 600 is a tablet', () {
      expect(defaults.isTablet(const Size(768, 1024)), isTrue);
    });

    test('it reads the shortest side, so landscape answers the same', () {
      expect(defaults.isTablet(const Size(1024, 768)), isTrue);
    });
  });

  group('the overrides', () {
    test('a tabletShortestSide of 700 makes a 600 x 900 window no tablet', () {
      expect(
        const CarinaBreakpoints(
          tabletShortestSide: 700,
        ).isTablet(const Size(600, 900)),
        isFalse,
      );
    });

    test('minGridWidth is 482 at the defaults: three tiles and two gaps', () {
      expect(defaults.minGridWidth, isPoints(482));
    });

    test('minGridWidth is 316 when two columns are enough', () {
      expect(
        const CarinaBreakpoints(minGridColumns: 2).minGridWidth,
        isPoints(316),
      );
    });

    test('a narrower minimum grid lowers the detail pane threshold', () {
      expect(
        detailPaneThreshold(
          TextScaler.noScaling,
          breakpoints: const CarinaBreakpoints(minGridColumns: 2),
        ),
        isPoints(1030),
      );
    });
  });

  group('the token-derived defaults', () {
    test('detailScalingHeight is 107.75: a touch target and three lines', () {
      expect(defaults.detailScalingHeight, isPoints(107.75));
    });

    test('which is what makes the height floor 387.75 at scale 1.0', () {
      expect(
        defaults.detailFixedHeight + defaults.detailScalingHeight,
        isPoints(387.75),
      );
      expect(detailPaneHeightFloor(TextScaler.noScaling), isPoints(387.75));
    });
  });
}
