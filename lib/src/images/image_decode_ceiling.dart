import 'package:flutter/widgets.dart';

/// Physical pixels an image should decode at when it is drawn into a box
/// [logicalExtent] points on its constrained side.
///
/// Pass a *constant* extent, not one read off a laid-out box. A ceiling
/// computed from a laid-out width keys a fresh `ResizeImage` entry on every
/// reflow — a rotation, a rail opening, a pane opening — so an image already in
/// memory is decoded again and both bitmaps stay resident. Pass the widest box
/// the layout can produce and over-decode the narrow case instead.
///
/// The floor of 1 keeps a degenerate zero-extent layout away from
/// `ResizeImage`'s `height > 0` assertion.
int imageDecodePixels(BuildContext context, double logicalExtent) {
  final pixels = (logicalExtent * MediaQuery.devicePixelRatioOf(context))
      .round();
  return pixels < 1 ? 1 : pixels;
}
