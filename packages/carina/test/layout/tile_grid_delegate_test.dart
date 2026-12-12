// The grid geometry a fixed-max-width tile grid gets across a given width.
// Ported from fablum's shelf, with the card's geometry lifted out: carina
// ships no tile, so the cell's main-axis extent arrives as a parameter.
import 'package:carina/layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';
import '../helpers/pinned_window.dart';

void main() {
  // Grid widths, i.e. the window minus the grid's 16pt horizontal gutters.
  const androidShelf = 328.0; // 360dp phone
  const iphoneShelf = 361.0; // 393dp phone
  const ipadShelf = 802.0; // 834dp tablet

  /// A test-local image shape. Phase 16's item card owns the real one.
  const imageAspectRatio = 0.67;

  /// A test-local stand-in for a tile's lower strip: two lines of body text at
  /// the active scaler. It does not scale with the tile's width, which is the
  /// whole reason `tileExtent` is a function and not a `childAspectRatio`.
  double stripHeight(TextScaler scaler) => scaler.scale(17) * 2 * 1.25;

  /// Pumps a real `GridView` with the delegate under test and returns the
  /// tiles' rects, so column count and cell extent are proven together.
  Future<List<Rect>> tiles(
    WidgetTester tester,
    double width, {
    TextScaler scaler = TextScaler.noScaling,
  }) async {
    // The grid's own width, not a box inside the harness's 800x600 window: a
    // Center would clamp 802dp back to 800 and change the column arithmetic.
    pinWindow(Size(width, 1200));

    await pumpCarinaApp(
      tester,
      child: Builder(
        builder: (outer) => MediaQuery(
          data: MediaQuery.of(outer).copyWith(textScaler: scaler),
          child: GridView.builder(
            gridDelegate: tileGridDelegate(
              width,
              tileExtent: (tileWidth) =>
                  tileWidth / imageAspectRatio + stripHeight(scaler),
            ),
            itemCount: 12,
            itemBuilder: (_, index) => ColoredBox(
              color: Colors.red,
              child: SizedBox.expand(child: Text('$index')),
            ),
          ),
        ),
      ),
    );
    return [for (var i = 0; i < 6; i++) tester.getRect(find.text('$i'))];
  }

  int columnsIn(List<Rect> rects) =>
      rects.where((rect) => rect.top == rects.first.top).length;

  /// The room the cell leaves below the image.
  double stripOf(Rect tile) => tile.height - tile.width / imageAspectRatio;

  group('tileGridDelegate columns', () {
    testWidgets('a 328dp grid lays two columns', (tester) async {
      expect(columnsIn(await tiles(tester, androidShelf)), 2);
    });

    testWidgets('a 361dp grid lays three columns', (tester) async {
      expect(columnsIn(await tiles(tester, iphoneShelf)), 3);
    });

    testWidgets('an 802dp grid lays five columns', (tester) async {
      expect(columnsIn(await tiles(tester, ipadShelf)), 5);
    });

    test('tileColumnCount never answers zero, however narrow the grid', () {
      expect(tileColumnCount(0), 1);
      expect(tileColumnCount(40), 1);
      expect(tileColumnCount(androidShelf), 2);
      expect(tileColumnCount(ipadShelf), 5);
    });

    test('a wider maxTileWidth takes a column out', () {
      expect(
        tileColumnCount(
          ipadShelf,
          breakpoints: const CarinaBreakpoints(maxTileWidth: 250),
        ),
        4,
      );
    });
  });

  group('tileGridDelegate cell extent', () {
    testWidgets('the strip below the image does not vary with tile width', (
      tester,
    ) async {
      // The bug this shape fixes: a childAspectRatio makes the whole cell
      // proportional to the tile, so the room below the image grew with width
      // and the tile had to absorb it. A 328dp grid gives 156dp tiles, a
      // 361dp grid 110dp ones.
      final wide = await tiles(tester, androidShelf);
      final narrow = await tiles(tester, iphoneShelf);

      expect(stripOf(wide.first), closeTo(stripOf(narrow.first), 0.01));
      expect(wide.first.height, lessThan(360));
    });

    testWidgets('a larger text scale grows the strip', (tester) async {
      final atOne = await tiles(tester, androidShelf);
      final atTwo = await tiles(
        tester,
        androidShelf,
        scaler: const TextScaler.linear(2.0),
      );

      expect(stripOf(atTwo.first), greaterThan(stripOf(atOne.first) * 1.5));
    });

    testWidgets('rows keep the 24pt gutter', (tester) async {
      final rects = await tiles(tester, androidShelf);

      expect(rects[2].top - rects[0].bottom, closeTo(24, 0.01));
    });

    testWidgets('the tile width moves with the window, the decode ceiling '
        'must not', (tester) async {
      // Grid regions, not window widths: a 1032 pt tablet upright leaves
      // 699 pt for the grid once the rail, the divider and the padding are
      // taken, and a 1376 pt one sideways leaves 1043.
      final upright = await tiles(tester, 699);
      final sideways = await tiles(tester, 1043);

      expect(upright.first.width, closeTo(127.0, 0.05));
      expect(sideways.first.width, closeTo(135.3, 0.05));
      // Two numbers: a ceiling derived from a laid-out tile is two cache keys.
      expect(upright.first.width, isNot(closeTo(sideways.first.width, 1)));
    });
  });

  group('tileDecodeHeight', () {
    test('is one number whatever the grid region', () {
      // (150 + 16) / 0.67 * 2, rounded — the widest tile the delegate can hand
      // out at any extent, not the tile either region actually lays out.
      expect(tileDecodeHeight(2, imageAspectRatio: imageAspectRatio), 496);
    });

    test('grows with the device pixel ratio', () {
      expect(
        tileDecodeHeight(3, imageAspectRatio: imageAspectRatio),
        greaterThan(tileDecodeHeight(2, imageAspectRatio: imageAspectRatio)),
      );
    });

    test('a taller image shape raises the ceiling', () {
      expect(
        tileDecodeHeight(2, imageAspectRatio: 0.5),
        greaterThan(tileDecodeHeight(2, imageAspectRatio: imageAspectRatio)),
      );
    });
  });
}
