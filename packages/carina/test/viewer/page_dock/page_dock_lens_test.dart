// Ported from komiro's
// `test/features/reader/widgets/cbz_dock/cbz_page_dock_scale_test.dart` — all
// 26 cases across the five groups, rename only.
import 'package:carina/viewer.dart';
import 'package:flutter_test/flutter_test.dart';

// Layout constants mirroring the dock geometry used in page_dock.dart.
const double _startPadding = 16;
const double _thumbWidth = 53.6;
const double _stride = 57.6;

double _restCenterX(int i, {double scrollOffset = 0}) =>
    _startPadding + i * _stride + _thumbWidth / 2 - scrollOffset;

PageDockLensField _field({
  int focalIndex = 5,
  int itemCount = 40,
  double scrollOffset = 0,
}) => pageDockLensTransforms(
  scrollOffset: scrollOffset,
  focalX: _restCenterX(focalIndex, scrollOffset: scrollOffset),
  itemCount: itemCount,
  startPadding: _startPadding,
  thumbWidth: _thumbWidth,
  stride: _stride,
);

/// Rendered horizontal centre of thumbnail [i] = its rest centre plus the push
/// the lens applies to it.
double _renderedCenterX(
  PageDockLensField field,
  int i, {
  double scrollOffset = 0,
}) =>
    _restCenterX(i, scrollOffset: scrollOffset) +
    field.transformFor(i).translateX;

void main() {
  group('pageDockLensScale', () {
    const focalX = 300.0;
    const sigmaPx = 80.0;

    test('peaks at maxScale when the item centre sits on the focal point', () {
      expect(
        pageDockLensScale(
          itemCenterX: focalX,
          focalX: focalX,
          sigmaPx: sigmaPx,
        ),
        closeTo(pageDockMaxScale, 0.0001),
      );
    });

    test('is symmetric around the focal point', () {
      final left = pageDockLensScale(
        itemCenterX: focalX - 40,
        focalX: focalX,
        sigmaPx: sigmaPx,
      );
      final right = pageDockLensScale(
        itemCenterX: focalX + 40,
        focalX: focalX,
        sigmaPx: sigmaPx,
      );
      expect(left, closeTo(right, 0.0001));
    });

    test('falls off monotonically with pixel distance from the focus', () {
      final d1 = pageDockLensScale(
        itemCenterX: focalX + 20,
        focalX: focalX,
        sigmaPx: sigmaPx,
      );
      final d2 = pageDockLensScale(
        itemCenterX: focalX + 60,
        focalX: focalX,
        sigmaPx: sigmaPx,
      );
      final d3 = pageDockLensScale(
        itemCenterX: focalX + 120,
        focalX: focalX,
        sigmaPx: sigmaPx,
      );
      expect(d1, greaterThan(d2));
      expect(d2, greaterThan(d3));
    });

    test('stays within [minScale, maxScale] across a wide sweep', () {
      for (var i = -400; i <= 400; i += 10) {
        final scale = pageDockLensScale(
          itemCenterX: focalX + i,
          focalX: focalX,
          sigmaPx: sigmaPx,
        );
        expect(scale, inInclusiveRange(pageDockMinScale, pageDockMaxScale));
      }
    });
  });

  group('pageDockLensTransforms', () {
    test('the focal item has zero horizontal push', () {
      expect(_field().transformFor(5).translateX, closeTo(0, 0.0001));
    });

    test('items right of the focus are pushed right, left items left', () {
      final f = _field();
      expect(f.transformFor(6).translateX, greaterThan(0));
      expect(f.transformFor(7).translateX, greaterThan(0));
      expect(f.transformFor(4).translateX, lessThan(0));
      expect(f.transformFor(3).translateX, lessThan(0));
    });

    test('push magnitudes are symmetric for mirrored positions', () {
      final f = _field();
      expect(
        f.transformFor(6).translateX,
        closeTo(-f.transformFor(4).translateX, 0.0001),
      );
      expect(
        f.transformFor(7).translateX,
        closeTo(-f.transformFor(3).translateX, 0.0001),
      );
    });

    test('out-of-window items carry the saturated edge plateau', () {
      // Interior focus so both window edges have real neighbours beyond them.
      final f = _field(focalIndex: 20);
      // The leftmost in-window item and the first item beyond it share the
      // same push (the plateau), so the boundary is continuous rather than
      // collapsing.
      final loEdge = f.transformFor(f.loIndex);
      final beyondLeft = f.transformFor(f.loIndex - 1);
      expect(beyondLeft.translateX, closeTo(f.leftPlateauX, 0.0001));
      expect(beyondLeft.translateX, closeTo(loEdge.translateX, 0.0001));
      expect(beyondLeft.scale, pageDockMinScale);

      final hiEdge = f.transformFor(f.hiIndex);
      final beyondRight = f.transformFor(f.hiIndex + 1);
      expect(beyondRight.translateX, closeTo(f.rightPlateauX, 0.0001));
      expect(beyondRight.translateX, closeTo(hiEdge.translateX, 0.0001));
      expect(beyondRight.scale, pageDockMinScale);
    });

    test('no thumbnail overlaps its neighbour at the window boundary', () {
      final f = _field(focalIndex: 20);
      // Rendered thumbnails at rest scale are this wide.
      const restThumbWidth = _thumbWidth * pageDockMinScale;
      // Check across both window edges (where the unsaturated push used to
      // collapse the gap) and through the magnified centre.
      for (var i = f.loIndex; i < f.hiIndex + 2; i++) {
        final gap = _renderedCenterX(f, i + 1) - _renderedCenterX(f, i);
        expect(
          gap,
          greaterThanOrEqualTo(restThumbWidth),
          reason: 'thumbs $i and ${i + 1} overlap: centre gap $gap',
        );
      }
    });

    test('windowed map stays bounded regardless of itemCount', () {
      // The lens only materializes a ~3 sigma window around the focus, so the
      // per-frame map never grows with item count. Bound is
      // 2 * ceil(3 * pageDockSigmaStrides) + 1 indices.
      final bound = 2 * (3 * pageDockSigmaStrides).ceil() + 1;
      for (final focalIndex in [10, 2500, 4990]) {
        final f = _field(focalIndex: focalIndex, itemCount: 5000);
        expect(
          f.windowed.length,
          lessThanOrEqualTo(bound),
          reason:
              'focalIndex=$focalIndex produced ${f.windowed.length} entries',
        );
      }
    });

    test('scale strictly decreases moving away from the focus', () {
      final f = _field();
      expect(f.transformFor(5).scale, greaterThan(f.transformFor(6).scale));
      expect(f.transformFor(6).scale, greaterThan(f.transformFor(7).scale));
      expect(f.transformFor(5).scale, greaterThan(f.transformFor(4).scale));
      expect(f.transformFor(4).scale, greaterThan(f.transformFor(3).scale));
    });

    test('vertical lift is non-positive and peaks at the focal item', () {
      final f = _field();
      for (final transform in f.windowed.values) {
        expect(transform.translateY, lessThanOrEqualTo(0));
      }
      expect(
        f.transformFor(5).translateY,
        lessThan(f.transformFor(6).translateY),
      );
      expect(
        f.transformFor(5).translateY,
        lessThan(f.transformFor(4).translateY),
      );
    });

    test('honours scroll offset when locating the focal index', () {
      // With a one-stride scroll offset, the item whose rest centre lands on
      // the focal point shifts by one index.
      final f = pageDockLensTransforms(
        scrollOffset: _stride,
        focalX: _restCenterX(5),
        itemCount: 40,
        startPadding: _startPadding,
        thumbWidth: _thumbWidth,
        stride: _stride,
      );
      expect(f.transformFor(6).translateX, closeTo(0, 0.0001));
    });

    test('rest transform sits at the minimum scale with no offset', () {
      expect(PageDockItemTransform.rest.scale, pageDockMinScale);
      expect(PageDockItemTransform.rest.translateX, 0);
      expect(PageDockItemTransform.rest.translateY, 0);
    });
  });

  group('pageDockFocalIndex', () {
    int focal(double x, {double scrollOffset = 0, int itemCount = 40}) =>
        pageDockFocalIndex(
          focalX: x,
          scrollOffset: scrollOffset,
          startPadding: _startPadding,
          thumbWidth: _thumbWidth,
          stride: _stride,
          itemCount: itemCount,
        );

    test('returns the index whose rest centre sits on the focal x', () {
      expect(focal(_restCenterX(7)), 7);
    });

    test('rounds to the nearest centre', () {
      expect(focal(_restCenterX(7) + _stride * 0.49), 7);
      expect(focal(_restCenterX(7) + _stride * 0.51), 8);
    });

    test('honours scroll offset', () {
      expect(focal(_restCenterX(7), scrollOffset: _stride), 8);
    });

    test('clamps below zero and above the last index', () {
      expect(focal(-9999), 0);
      expect(focal(99999, itemCount: 12), 11);
    });
  });

  group('pageDockVisualIndexAt', () {
    int visual(
      double tapX, {
      required int currentUnitIndex,
      double scrollOffset = 0,
      int itemCount = 40,
    }) => pageDockVisualIndexAt(
      tapX: tapX,
      scrollOffset: scrollOffset,
      currentUnitIndex: currentUnitIndex,
      itemCount: itemCount,
      startPadding: _startPadding,
      thumbWidth: _thumbWidth,
      stride: _stride,
    );

    test('returns the current unit when its rest centre is tapped', () {
      // The idle lens sits on the current unit, whose push is zero, so its
      // rendered centre equals its rest centre.
      expect(visual(_restCenterX(5), currentUnitIndex: 5), 5);
    });

    test(
      'tapping the rendered centre of an out-of-window thumbnail returns that '
      'index, not its neighbour (the +1 regression)',
      () {
        const current = 5;
        final field = _field(focalIndex: current);
        // Index 12 is beyond the ~5-item lens window, so it carries the full
        // saturated plateau push — the worst case for the old rest-only tap.
        final renderedX = _renderedCenterX(field, 12);

        // The old rest-grid hit test rounds this displaced x up to 13.
        expect(
          pageDockFocalIndex(
            focalX: renderedX,
            scrollOffset: 0,
            startPadding: _startPadding,
            thumbWidth: _thumbWidth,
            stride: _stride,
            itemCount: 40,
          ),
          13,
          reason: 'guards that this x actually reproduced the off-by-one',
        );

        // The visual-aware hit test lands on the thumbnail the user saw.
        expect(visual(renderedX, currentUnitIndex: current), 12);
      },
    );

    test('resolves pushed in-window thumbnails on both sides of the focus', () {
      const current = 20;
      final field = _field(focalIndex: current);
      for (final i in [17, 18, 19, 21, 22, 23]) {
        expect(
          visual(_renderedCenterX(field, i), currentUnitIndex: current),
          i,
          reason: 'rendered centre of thumb $i should resolve to $i',
        );
      }
    });

    test('honours scroll offset', () {
      const current = 10;
      const offset = _stride * 3;
      final field = pageDockLensTransforms(
        scrollOffset: offset,
        focalX: pageDockLensFocalX(
          pointerDx: null,
          currentUnitIndex: current,
          scrollOffset: offset,
          startPadding: _startPadding,
          thumbWidth: _thumbWidth,
          stride: _stride,
        ),
        itemCount: 40,
        startPadding: _startPadding,
        thumbWidth: _thumbWidth,
        stride: _stride,
      );
      final renderedX =
          _restCenterX(18, scrollOffset: offset) +
          field.transformFor(18).translateX;
      expect(
        visual(renderedX, currentUnitIndex: current, scrollOffset: offset),
        18,
      );
    });

    test('clamps below zero and above the last index', () {
      expect(visual(-9999, currentUnitIndex: 5), 0);
      expect(visual(99999, currentUnitIndex: 5, itemCount: 12), 11);
    });
  });

  group('pageDockLensFocalX', () {
    test('returns the finger x when a pointer is on the strip', () {
      expect(
        pageDockLensFocalX(
          pointerDx: 123.4,
          currentUnitIndex: 5,
          scrollOffset: 80,
          startPadding: _startPadding,
          thumbWidth: _thumbWidth,
          stride: _stride,
        ),
        123.4,
      );
    });

    test('falls back to the current unit rest centre when no pointer', () {
      expect(
        pageDockLensFocalX(
          pointerDx: null,
          currentUnitIndex: 5,
          scrollOffset: 0,
          startPadding: _startPadding,
          thumbWidth: _thumbWidth,
          stride: _stride,
        ),
        closeTo(_restCenterX(5), 0.0001),
      );
    });

    test('shifts the fallback focal point left as the strip scrolls', () {
      expect(
        pageDockLensFocalX(
          pointerDx: null,
          currentUnitIndex: 5,
          scrollOffset: _stride,
          startPadding: _startPadding,
          thumbWidth: _thumbWidth,
          stride: _stride,
        ),
        closeTo(_restCenterX(5, scrollOffset: _stride), 0.0001),
      );
    });
  });
}
