// The one rule that decides a window's layout. Every case here is a pure
// function of a window size and a text scaler: no device, no orientation, no
// platform, no network.
import 'package:carina/layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';
import '../helpers/pinned_window.dart';

void main() {
  const noScaling = TextScaler.noScaling;
  const oneAndAHalf = TextScaler.linear(1.5);
  const double2 = TextScaler.linear(2.0);
  const defaults = CarinaBreakpoints();

  /// Doubles that come out of a multiply-and-divide; the assertions are exact
  /// figures, so the tolerance only absorbs the last bit of the division.
  Matcher isPoints(double value) => moreOrLessEquals(value, epsilon: 1e-9);

  group('the bands, by width', () {
    test('below 600 is one scrolling column', () {
      expect(
        adaptiveLayoutFor(const Size(599, 900), noScaling).kind,
        AdaptiveLayoutKind.single,
      );
    });

    test('600 is the first rail-and-grid window', () {
      expect(
        adaptiveLayoutFor(const Size(600, 900), noScaling).kind,
        AdaptiveLayoutKind.railGrid,
      );
    });

    test('a tablet upright gets the rail and the grid', () {
      expect(
        adaptiveLayoutFor(const Size(768, 1024), noScaling).kind,
        AdaptiveLayoutKind.railGrid,
      );
    });

    test('a wide, short window reads its width, not its shortest side', () {
      // isTablet(Size(900, 599)) is false — that is the orientation lock's
      // question, and this is not it.
      final layout = adaptiveLayoutFor(const Size(900, 599), noScaling);
      expect(layout.kind, AdaptiveLayoutKind.railGrid);
      expect(layout.isSingleColumn, isFalse);
    });

    test('1000 x 500 keeps the rail, with 667 points of grid', () {
      final layout = adaptiveLayoutFor(const Size(1000, 500), noScaling);
      expect(layout.kind, AdaptiveLayoutKind.railGrid);
      expect(layout.gridWidth, isPoints(667));
    });

    test('the detail pane arrives at the threshold, not above it', () {
      expect(
        adaptiveLayoutFor(const Size(1195, 900), noScaling).kind,
        AdaptiveLayoutKind.railGrid,
      );
      expect(
        adaptiveLayoutFor(const Size(1196, 900), noScaling).kind,
        AdaptiveLayoutKind.railGridDetail,
      );
    });
  });

  group('the pane threshold is a sum, not a constant', () {
    test('1196 at scale 1.0, 1536 at 1.5, 1876 at 2.0', () {
      expect(detailPaneThreshold(noScaling), isPoints(1196));
      expect(detailPaneThreshold(oneAndAHalf), isPoints(1536));
      expect(detailPaneThreshold(double2), isPoints(1876));
    });

    test('doubling the text size turns a pane window into a sheet window', () {
      expect(
        adaptiveLayoutFor(const Size(1280, 800), noScaling).hasDetail,
        isTrue,
      );
      expect(
        adaptiveLayoutFor(const Size(1280, 800), double2).kind,
        AdaptiveLayoutKind.railGrid,
      );
    });
  });

  group('the pane height floor', () {
    test('387.75 at scale 1.0, 441.625 at 1.5, 495.5 at 2.0', () {
      expect(detailPaneHeightFloor(noScaling), isPoints(387.75));
      expect(detailPaneHeightFloor(oneAndAHalf), isPoints(441.625));
      expect(detailPaneHeightFloor(double2), isPoints(495.5));
    });

    test('1280 x 360 is wide enough for a pane and too short for one', () {
      final layout = adaptiveLayoutFor(const Size(1280, 360), noScaling);
      expect(layout.kind, AdaptiveLayoutKind.railGrid);
      expect(layout.gridWidth, isPoints(947));
      expect(layout.detailWidth, 0);
    });

    test('1280 x 400 clears the floor', () {
      expect(
        adaptiveLayoutFor(const Size(1280, 400), noScaling).kind,
        AdaptiveLayoutKind.railGridDetail,
      );
    });

    test('1280 x 480 at double text size is demoted twice over', () {
      // 480 is under that scaler's 495.5 floor and 1280 is under its 1876
      // threshold: both demotions at once, and the detail region is kept.
      expect(
        adaptiveLayoutFor(const Size(1280, 480), double2).kind,
        AdaptiveLayoutKind.railGrid,
      );
    });
  });

  group('grid width', () {
    test('the published windows, with and without the pane', () {
      expect(
        adaptiveLayoutFor(const Size(800, 1024), noScaling).gridWidth,
        isPoints(467),
      );
      expect(
        adaptiveLayoutFor(const Size(1032, 1376), noScaling).gridWidth,
        isPoints(699),
      );
      expect(
        adaptiveLayoutFor(const Size(1280, 800), noScaling).gridWidth,
        isPoints(566),
      );
      expect(
        adaptiveLayoutFor(const Size(1376, 1032), noScaling).gridWidth,
        isPoints(662),
      );
    });

    test('a pane takes exactly its own width plus one hairline', () {
      const window = Size(1376, 1032);
      final withPane = adaptiveLayoutFor(window, noScaling);
      final withoutPane = adaptiveLayoutFor(const Size(1376, 300), noScaling);
      expect(
        withoutPane.gridWidth - withPane.gridWidth,
        isPoints(withPane.detailWidth + defaults.dividerWidth),
      );
    });
  });

  group('the clamp', () {
    test('a 600-point window at double text size is single-column', () {
      // The rail alone is 600 points there: the old subtraction computed -33.
      final layout = adaptiveLayoutFor(const Size(600, 800), double2);
      expect(layout.kind, AdaptiveLayoutKind.single);
      expect(layout.gridWidth, 600);
      expect(layout.railWidth, 0);
    });

    test('the rail stops fitting below 633 at 1.5 and below 783 at 2.0', () {
      expect(
        adaptiveLayoutFor(const Size(632, 900), oneAndAHalf).kind,
        AdaptiveLayoutKind.single,
      );
      expect(
        adaptiveLayoutFor(const Size(633, 900), oneAndAHalf).kind,
        AdaptiveLayoutKind.railGrid,
      );
      expect(
        adaptiveLayoutFor(const Size(782, 900), double2).kind,
        AdaptiveLayoutKind.single,
      );
      expect(
        adaptiveLayoutFor(const Size(783, 900), double2).kind,
        AdaptiveLayoutKind.railGrid,
      );
    });

    test('no window between 320 and 2000 points computes a negative grid', () {
      for (final scaler in [noScaling, oneAndAHalf, double2]) {
        for (var width = 320.0; width <= 2000; width++) {
          final layout = adaptiveLayoutFor(Size(width, 900), scaler);
          expect(
            layout.gridWidth,
            greaterThan(0),
            reason: 'width $width at $scaler',
          );
          if (!layout.isSingleColumn) {
            expect(
              layout.gridWidth,
              greaterThanOrEqualTo(defaults.maxTileWidth),
              reason: 'width $width at $scaler leaves less than one tile',
            );
          }
        }
      }
    });
  });

  group('the breakpoints are the seam', () {
    test('an app that raises compactMaxWidth keeps one column for longer', () {
      const raised = CarinaBreakpoints(compactMaxWidth: 900);
      expect(
        adaptiveLayoutFor(
          const Size(800, 1024),
          noScaling,
          breakpoints: raised,
        ).kind,
        AdaptiveLayoutKind.single,
      );
      expect(
        adaptiveLayoutFor(
          const Size(900, 1024),
          noScaling,
          breakpoints: raised,
        ).kind,
        AdaptiveLayoutKind.railGrid,
      );
    });
  });

  group('AdaptiveLayout.of reads the window it is built in', () {
    Future<AdaptiveLayout> layoutIn(
      WidgetTester tester,
      Size window, {
      TextScaler scaler = TextScaler.noScaling,
    }) async {
      pinWindow(window);

      late AdaptiveLayout seen;
      await pumpCarinaApp(
        tester,
        child: Builder(
          builder: (outer) => MediaQuery(
            data: MediaQuery.of(outer).copyWith(textScaler: scaler),
            child: Builder(
              builder: (context) {
                seen = AdaptiveLayout.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return seen;
    }

    testWidgets('a phone window', (tester) async {
      expect(
        (await layoutIn(tester, const Size(390, 844))).isSingleColumn,
        isTrue,
      );
    });

    testWidgets('a tablet window sideways', (tester) async {
      final layout = await layoutIn(tester, const Size(1280, 800));
      expect(layout.kind, AdaptiveLayoutKind.railGridDetail);
      expect(layout.railWidth, isPoints(300));
      expect(layout.detailWidth, isPoints(380));
    });

    testWidgets('the same window at double text size', (tester) async {
      final layout = await layoutIn(
        tester,
        const Size(1280, 800),
        scaler: double2,
      );
      expect(layout.kind, AdaptiveLayoutKind.railGrid);
      expect(layout.railWidth, isPoints(600));
    });
  });

  group('columns, counted from the one delegate', () {
    /// Pumps a real `GridView` over [gridWidth] and counts the tiles in its
    /// first row — the harness shape of `tile_grid_delegate_test.dart`.
    Future<int> columns(WidgetTester tester, double gridWidth) async {
      pinWindow(Size(gridWidth, 1400));

      await pumpCarinaApp(
        tester,
        child: GridView.builder(
          gridDelegate: tileGridDelegate(
            gridWidth,
            // The cell's height is not what this group measures; a literal
            // keeps the count free of any card's geometry.
            tileExtent: (_) => 200,
          ),
          itemCount: 12,
          itemBuilder: (_, index) => ColoredBox(
            color: const Color(0xFFFF0000),
            child: SizedBox.expand(child: Text('$index')),
          ),
        ),
      );
      final rects = [
        for (var i = 0; i < 8; i++) tester.getRect(find.text('$i')),
      ];
      return rects.where((rect) => rect.top == rects.first.top).length;
    }

    double gridFor(double width) =>
        adaptiveLayoutFor(Size(width, 1400), noScaling).gridWidth;

    /// The same window too short for a pane, so the grid keeps the pane's room.
    double gridForShort(double width) =>
        adaptiveLayoutFor(Size(width, 360), noScaling).gridWidth;

    testWidgets('600 lays two columns', (tester) async {
      expect(gridFor(600), isPoints(267));
      expect(await columns(tester, gridFor(600)), 2);
    });

    testWidgets('the third column first appears at 666', (tester) async {
      expect(gridFor(666), isPoints(333));
      expect(await columns(tester, gridFor(666)), 3);
    });

    testWidgets('800 lays three columns', (tester) async {
      expect(await columns(tester, gridFor(800)), 3);
    });

    testWidgets('1032 lays five columns', (tester) async {
      expect(await columns(tester, gridFor(1032)), 5);
    });

    testWidgets('1280 lays six, and four beside the pane', (tester) async {
      expect(await columns(tester, gridForShort(1280)), 6);
      expect(await columns(tester, gridFor(1280)), 4);
    });

    testWidgets('1376 lays seven, and four beside the pane', (tester) async {
      expect(await columns(tester, gridForShort(1376)), 7);
      expect(await columns(tester, gridFor(1376)), 4);
    });
  });
}
