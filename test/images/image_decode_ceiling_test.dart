import 'package:carina/images.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pinned_window.dart';

/// The draw-side half of the memory contract: a constant logical extent and
/// the device pixel ratio give the ceiling an image decodes at.
///
/// No donor file exists — fablum duplicates this arithmetic at four sites — so
/// this suite was written before the function.
void main() {
  /// [imageDecodePixels] read from a pumped context in the current window.
  Future<int> ceilingFor(WidgetTester tester, double logicalExtent) async {
    late int pixels;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          pixels = imageDecodePixels(context, logicalExtent);
          return const SizedBox.shrink();
        },
      ),
    );
    return pixels;
  }

  testWidgets('166 pt at devicePixelRatio 3 is 498 px', (tester) async {
    pinWindow(const Size(400, 900), devicePixelRatio: 3);

    expect(await ceilingFor(tester, 166), 498);
  });

  testWidgets('166 pt at devicePixelRatio 1 is 166 px', (tester) async {
    pinWindow(const Size(400, 900));

    expect(await ceilingFor(tester, 166), 166);
  });

  testWidgets('a zero extent floors at 1, not 0', (tester) async {
    // ResizeImage asserts height > 0, so a degenerate layout must not reach it
    // with a zero ceiling.
    pinWindow(const Size(400, 900), devicePixelRatio: 3);

    expect(await ceilingFor(tester, 0), 1);
  });

  testWidgets('the ceiling does not move when the window reflows', (
    tester,
  ) async {
    // The stability property. A ceiling computed from a laid-out box keys a
    // fresh ResizeImage entry on every reflow — a rotation, a rail opening —
    // so the image already in memory is decoded again and both bitmaps stay
    // resident. A constant extent at one pixel ratio must answer the same
    // number in portrait and landscape.
    pinWindow(const Size(400, 900), devicePixelRatio: 3);
    final portrait = await ceilingFor(tester, 166);

    pinWindow(const Size(900, 400), devicePixelRatio: 3);
    final landscape = await ceilingFor(tester, 166);

    expect(landscape, portrait);
  });
}
