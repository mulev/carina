import 'package:flutter/material.dart';

import '../../design_system/theme/spacing.dart';
import 'page_dock_item.dart';
import 'page_dock_lens.dart';

/// Spacing between adjacent dock thumbnails.
const double pageDockStripItemSpacing = 4;

/// The horizontally-scrolling fisheye thumbnail strip of the page dock.
///
/// Magnifies the thumbnail under the lens focal point — the finger when
/// [pointerDx] is set, otherwise the current unit — and rebuilds the lens on
/// every scroll frame.
class PageDockStrip extends StatelessWidget {
  /// Lays [unitCount] thumbnails out under the lens.
  const PageDockStrip({
    required this.scrollController,
    required this.unitCount,
    required this.currentUnitIndex,
    required this.thumbnails,
    required this.pointerDx,
    required this.animation,
    super.key,
  });

  /// Width of one thumbnail at rest.
  static const double thumbWidth = pageDockBaseHeight * pageDockThumbAspect;

  /// Centre-to-centre distance between neighbouring thumbnails.
  static const double stride = thumbWidth + pageDockStripItemSpacing;

  /// Drives the horizontal list, and the lens with it.
  final ScrollController scrollController;

  /// How many units the item has.
  final int unitCount;

  /// The unit on screen, which the idle lens rests on.
  final int currentUnitIndex;

  /// Thumbnail files by unit index; a missing entry renders a placeholder.
  final Map<int, String> thumbnails;

  /// Strip-local x of the active finger, or null when nothing is touching the
  /// strip; drives the lens focal point.
  final double? pointerDx;

  /// The dock's entrance animation, handed to every thumbnail.
  final Animation<double> animation;

  double get _scrollOffset =>
      scrollController.hasClients ? scrollController.offset : 0.0;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: scrollController,
    builder: (context, _) {
      final field = pageDockLensTransforms(
        scrollOffset: _scrollOffset,
        focalX: pageDockLensFocalX(
          pointerDx: pointerDx,
          currentUnitIndex: currentUnitIndex,
          scrollOffset: _scrollOffset,
          startPadding: CarinaSpacing.md,
          thumbWidth: thumbWidth,
          stride: stride,
        ),
        itemCount: unitCount,
        startPadding: CarinaSpacing.md,
        thumbWidth: thumbWidth,
        stride: stride,
      );
      return ListView.separated(
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.md),
        itemCount: unitCount,
        separatorBuilder: (_, _) =>
            const SizedBox(width: pageDockStripItemSpacing),
        itemBuilder: (context, index) {
          final transform = field.transformFor(index);
          return Align(
            alignment: Alignment.bottomCenter,
            child: PageDockItem(
              key: ValueKey('page-dock-thumb-$index'),
              unitIndex: index,
              imagePath: thumbnails[index],
              isCurrent: index == currentUnitIndex,
              showLabel: true,
              scale: transform.scale,
              translate: Offset(transform.translateX, transform.translateY),
              animation: animation,
            ),
          );
        },
      );
    },
  );
}
