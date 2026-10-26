import 'dart:math' as math;

/// Smallest fisheye scale — the dock's resting size, applied to thumbnails
/// outside the lens influence window.
const double pageDockMinScale = 0.55;

/// Largest fisheye scale, applied to the thumbnail under the focal point.
const double pageDockMaxScale = 1.0;

/// Peak upward lift (px) applied to the most-magnified thumbnail.
const double pageDockMaxLiftPx = 6.0;

/// Gaussian spread of the lens, expressed as a multiple of the item stride.
const double pageDockSigmaStrides = 1.5;

/// Resolved transform for one thumbnail under the fisheye lens.
class PageDockItemTransform {
  /// Holds one thumbnail's resolved scale and offset.
  const PageDockItemTransform({
    required this.scale,
    required this.translateX,
    required this.translateY,
  });

  /// Thumbnails outside the lens window sit at the resting size with no
  /// offset.
  static const rest = PageDockItemTransform(
    scale: pageDockMinScale,
    translateX: 0,
    translateY: 0,
  );

  /// How much larger than its layout size the thumbnail is drawn.
  final double scale;

  /// Horizontal push away from the lens focus, in pixels.
  final double translateX;

  /// Upward lift, in pixels, negative being up.
  final double translateY;
}

/// The fisheye lens transforms for a single frame.
///
/// [windowed] holds the per-index transforms for the bounded influence window
/// `[loIndex, hiIndex]`. Items outside the window are NOT materialized
/// (keeping per-frame work O(window) regardless of item count); they resolve
/// through [transformFor] to the saturated edge plateau — the constant push
/// the strip has accumulated by the window edge. Shifting out-of-window items
/// by that plateau keeps the strip continuous across the boundary, so the
/// outermost magnified thumbnail never collides with its stationary
/// neighbour.
class PageDockLensField {
  /// Holds one frame's resolved lens.
  const PageDockLensField({
    required this.windowed,
    required this.loIndex,
    required this.hiIndex,
    required this.leftPlateauX,
    required this.rightPlateauX,
    this.minScale = pageDockMinScale,
  });

  /// No item is within the lens — every thumbnail rests at the minimum scale.
  static const empty = PageDockLensField(
    windowed: {},
    loIndex: 0,
    hiIndex: -1,
    leftPlateauX: 0,
    rightPlateauX: 0,
  );

  /// Transforms for the indices inside the influence window.
  final Map<int, PageDockItemTransform> windowed;

  /// First index inside the window.
  final int loIndex;

  /// Last index inside the window.
  final int hiIndex;

  /// Constant push carried by every item left of the window (the leftmost
  /// in-window item's translateX).
  final double leftPlateauX;

  /// Constant push carried by every item right of the window.
  final double rightPlateauX;

  /// The resting scale everything outside the window is drawn at.
  final double minScale;

  /// Transform for thumbnail [i]: the windowed value inside
  /// `[loIndex, hiIndex]`, otherwise the resting scale shifted by the
  /// saturated edge plateau so the boundary stays continuous.
  PageDockItemTransform transformFor(int i) {
    if (i >= loIndex && i <= hiIndex) {
      return windowed[i] ?? PageDockItemTransform.rest;
    }
    final plateau = i < loIndex ? leftPlateauX : rightPlateauX;
    return PageDockItemTransform(
      scale: minScale,
      translateX: plateau,
      translateY: 0,
    );
  }
}

/// Horizontal pixel the fisheye lens is centred on.
///
/// While a finger is on the strip ([pointerDx] non-null) the lens sits under
/// it (macOS-dock behaviour); otherwise it tracks the current unit's rest
/// centre, so the bump rides that unit as the strip scrolls and snaps back to
/// it once the finger lifts.
double pageDockLensFocalX({
  required double? pointerDx,
  required int currentUnitIndex,
  required double scrollOffset,
  required double startPadding,
  required double thumbWidth,
  required double stride,
}) {
  if (pointerDx != null) return pointerDx;
  return startPadding +
      currentUnitIndex * stride +
      thumbWidth / 2 -
      scrollOffset;
}

/// Unit index whose rest centre is nearest the lens focal point [focalX],
/// clamped to a valid index.
///
/// Shared by the fisheye lens and the strip tap so "what magnifies under the
/// finger" and "what a tap navigates to" are the same index by construction.
int pageDockFocalIndex({
  required double focalX,
  required double scrollOffset,
  required double startPadding,
  required double thumbWidth,
  required double stride,
  required int itemCount,
}) {
  final raw = ((focalX - startPadding - thumbWidth / 2 + scrollOffset) / stride)
      .round();
  return raw.clamp(0, itemCount - 1);
}

/// Unit index whose *rendered* centre is nearest the tap [tapX].
///
/// [pageDockFocalIndex] inverts the flat rest grid, but thumbnails are painted
/// at their rest centre plus the idle fisheye "part-the-sea" push (the lens
/// rests on [currentUnitIndex] until a finger lands). For units outside the
/// lens window that push approaches a full stride, so a rest-only hit test
/// resolves a tap to the neighbouring slot. This inverts the geometry the user
/// actually sees: it builds the idle lens field and returns the index whose
/// rendered centre is closest to [tapX]. Seeds from the rest-grid guess and
/// searches a small neighbourhood — the displacement never exceeds ~1 stride
/// and thumbnail order is preserved, so the true nearest is local.
int pageDockVisualIndexAt({
  required double tapX,
  required double scrollOffset,
  required int currentUnitIndex,
  required int itemCount,
  required double startPadding,
  required double thumbWidth,
  required double stride,
}) {
  final field = pageDockLensTransforms(
    scrollOffset: scrollOffset,
    focalX: pageDockLensFocalX(
      pointerDx: null,
      currentUnitIndex: currentUnitIndex,
      scrollOffset: scrollOffset,
      startPadding: startPadding,
      thumbWidth: thumbWidth,
      stride: stride,
    ),
    itemCount: itemCount,
    startPadding: startPadding,
    thumbWidth: thumbWidth,
    stride: stride,
  );

  double renderedCenterX(int i) =>
      startPadding +
      i * stride +
      thumbWidth / 2 -
      scrollOffset +
      field.transformFor(i).translateX;

  final seed = pageDockFocalIndex(
    focalX: tapX,
    scrollOffset: scrollOffset,
    startPadding: startPadding,
    thumbWidth: thumbWidth,
    stride: stride,
    itemCount: itemCount,
  );

  var best = seed;
  var bestDist = (renderedCenterX(seed) - tapX).abs();
  for (var d = 1; d <= 3; d++) {
    for (final i in [seed - d, seed + d]) {
      if (i < 0 || i >= itemCount) continue;
      final dist = (renderedCenterX(i) - tapX).abs();
      if (dist < bestDist) {
        bestDist = dist;
        best = i;
      }
    }
  }
  return best;
}

/// Fisheye scale for a thumbnail whose (scroll-adjusted) centre is
/// [itemCenterX], magnified around [focalX].
///
/// Gaussian falloff in pixels; peaks at the focal point and never leaves
/// `[minScale, maxScale]`.
double pageDockLensScale({
  required double itemCenterX,
  required double focalX,
  required double sigmaPx,
  double minScale = pageDockMinScale,
  double maxScale = pageDockMaxScale,
}) {
  final d = itemCenterX - focalX;
  final gaussian = math.exp(-(d * d) / (2 * sigmaPx * sigmaPx));
  return minScale + (maxScale - minScale) * gaussian;
}

/// Per-index fisheye transforms for the indices whose rest position falls
/// within the lens influence window (~3σ either side of [focalX]), plus the
/// saturated edge plateaus for everything beyond it.
///
/// Callers resolve any index through [PageDockLensField.transformFor].
///
/// translateX "parts the sea": each in-window item is pushed away from the
/// focal point by the cumulative centre-to-centre growth of the thumbnails
/// between it and the focus, measured against the resting [minScale] baseline.
/// translateY lifts proportional to how magnified the item is, peaking at the
/// focal item. Out-of-window items carry the window-edge push so the strip
/// stays continuous (no boundary collision).
PageDockLensField pageDockLensTransforms({
  required double scrollOffset,
  required double focalX,
  required int itemCount,
  required double startPadding,
  required double thumbWidth,
  required double stride,
  double minScale = pageDockMinScale,
  double maxScale = pageDockMaxScale,
  double maxLiftPx = pageDockMaxLiftPx,
}) {
  final sigmaPx = pageDockSigmaStrides * stride;
  final halfWindow = (3 * sigmaPx / stride).ceil();

  double restCenterX(int i) =>
      startPadding + i * stride + thumbWidth / 2 - scrollOffset;

  // Focal index = nearest item to the focal point in rest space.
  final focalIndex = pageDockFocalIndex(
    focalX: focalX,
    scrollOffset: scrollOffset,
    startPadding: startPadding,
    thumbWidth: thumbWidth,
    stride: stride,
    itemCount: itemCount,
  );
  final lo = math.max(0, focalIndex - halfWindow);
  final hi = math.min(itemCount - 1, focalIndex + halfWindow);
  if (lo > hi) return PageDockLensField.empty;

  // Pass 1: scales and the over-baseline visual width that drives the push.
  final scales = <int, double>{};
  final extraWidth = <int, double>{};
  for (var i = lo; i <= hi; i++) {
    final s = pageDockLensScale(
      itemCenterX: restCenterX(i),
      focalX: focalX,
      sigmaPx: sigmaPx,
      minScale: minScale,
      maxScale: maxScale,
    );
    scales[i] = s;
    extraWidth[i] = thumbWidth * (s - minScale);
  }

  double liftFor(double scale) =>
      -maxLiftPx * (scale - minScale) / (maxScale - minScale);

  final result = <int, PageDockItemTransform>{};
  final focalClamped = focalIndex.clamp(lo, hi);
  result[focalClamped] = PageDockItemTransform(
    scale: scales[focalClamped]!,
    translateX: 0,
    translateY: liftFor(scales[focalClamped]!),
  );

  // Cumulative centre-to-centre extra spacing outward from the focus. Each
  // step adds half of each neighbour's over-baseline width, so the push is
  // symmetric. The terminal value on each side is the saturated plateau for
  // out-of-window items: everything beyond the window shifts by it,
  // preserving rest spacing.
  var pushRight = 0.0;
  for (var i = focalClamped + 1; i <= hi; i++) {
    pushRight += (extraWidth[i - 1]! + extraWidth[i]!) / 2;
    result[i] = PageDockItemTransform(
      scale: scales[i]!,
      translateX: pushRight,
      translateY: liftFor(scales[i]!),
    );
  }
  var pushLeft = 0.0;
  for (var i = focalClamped - 1; i >= lo; i--) {
    pushLeft -= (extraWidth[i + 1]! + extraWidth[i]!) / 2;
    result[i] = PageDockItemTransform(
      scale: scales[i]!,
      translateX: pushLeft,
      translateY: liftFor(scales[i]!),
    );
  }

  return PageDockLensField(
    windowed: result,
    loIndex: lo,
    hiIndex: hi,
    leftPlateauX: pushLeft,
    rightPlateauX: pushRight,
    minScale: minScale,
  );
}
