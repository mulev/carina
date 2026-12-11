import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../design_system/components/toast_offsets.dart';
import '../../design_system/theme/colors.dart';
import '../../design_system/theme/spacing.dart';
import '../../design_system/theme/typography.dart';
import '../../l10n/carina_l10n_context.dart';
import 'page_dock_item.dart';
import 'page_dock_lens.dart';
import 'page_dock_strip.dart';

/// One thumbnail becoming available: the unit it belongs to, and the file the
/// app wrote it to.
///
/// Carina never produces one — decoding an item is the app's business.
final class PageThumbnail {
  /// Names the unit this thumbnail belongs to and the file holding it.
  const PageThumbnail({required this.unitIndex, required this.path});

  /// Index of the unit this thumbnail shows.
  final int unitIndex;

  /// Path of the image file the app wrote.
  final String path;
}

/// Gap between the dock surface and the bottom edge of the safe area.
const double _dockBottomInset = 4;

/// Blur applied behind the dock surface.
const double _dockBlurSigma = 20;

/// The thumbnail strip, presented as a dismissible overlay over the renderer.
///
/// Hand it to `ViewerSlots.pageDock` and the viewer's contents button opens
/// it instead of a sheet.
class PageDock extends StatefulWidget {
  /// Opens on [currentUnitIndex] of [unitCount] units.
  const PageDock({
    required this.unitCount,
    required this.currentUnitIndex,
    required this.initialThumbnails,
    required this.thumbnails,
    required this.onUnitSelected,
    required this.onDismiss,
    super.key,
    this.autoDismissAfter = const Duration(seconds: 5),
  });

  /// How many units the item has.
  final int unitCount;

  /// The unit on screen, which the lens rests on.
  final int currentUnitIndex;

  /// Thumbnails the app already has on disk, by unit index.
  final Map<int, String> initialThumbnails;

  /// Thumbnails the app finishes after the dock opens.
  final Stream<PageThumbnail> thumbnails;

  /// Called with the unit a tap resolved to.
  final ValueChanged<int> onUnitSelected;

  /// Called when the dock has decided it should go away.
  final VoidCallback onDismiss;

  /// How long the dock waits for interaction before dismissing itself.
  ///
  /// Zero or less means an outer surface owns the dock's lifetime and the
  /// dock never dismisses itself.
  final Duration autoDismissAfter;

  @override
  State<PageDock> createState() => _PageDockState();
}

class _PageDockState extends State<PageDock>
    with SingleTickerProviderStateMixin {
  final GlobalKey _surfaceKey = GlobalKey();
  late final AnimationController _controller;
  late final Animation<double> _animation;
  late final ScrollController _scrollController;
  late Map<int, String> _thumbnails;
  StreamSubscription<PageThumbnail>? _thumbnailSub;
  Timer? _autoDismissTimer;

  /// Strip-local x of the active finger, or null when nothing is touching the
  /// strip. Drives the fisheye focal point so the lens tracks the finger like
  /// the macOS dock; null falls the lens back onto the current unit.
  Offset? _pointerPosition;

  @override
  void initState() {
    super.initState();
    _thumbnails = Map<int, String>.of(widget.initialThumbnails);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 250),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _scrollController = ScrollController();
    _controller.forward();
    _resetAutoDismiss();
    _thumbnailSub = widget.thumbnails.listen(_onThumbnail);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerCurrentUnit();
      _publishHeight();
    });
  }

  @override
  void didUpdateWidget(PageDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A navigation rebuilds the dock with a new current unit; glide the strip
    // so the newly-opened unit sits under the lens instead of staying on the
    // previous one's scroll position.
    if (widget.currentUnitIndex != oldWidget.currentUnitIndex) {
      _centerCurrentUnit(animate: true);
    }
  }

  @override
  void dispose() {
    unawaited(_thumbnailSub?.cancel());
    _autoDismissTimer?.cancel();
    _scrollController.dispose();
    _controller.dispose();
    // The bottom edge is free again, so a toast may drop back down.
    CarinaBottomDock.instance.value = 0;
    super.dispose();
  }

  double get _scrollOffset =>
      _scrollController.hasClients ? _scrollController.offset : 0.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _dismiss,
          child: const SizedBox.expand(),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: _dockBottomInset,
          child: SafeArea(
            top: false,
            child: ClipRect(
              key: _surfaceKey,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: _dockBlurSigma,
                  sigmaY: _dockBlurSigma,
                ),
                child: ColoredBox(
                  color: colors.secondaryBackground.withValues(alpha: 0.7),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        // Extra height over the thumb leaves room for the
                        // number labels below the thumbs and the upward lift
                        // the centre thumbnail gains under the lens.
                        height: pageDockBaseHeight + 24 + pageDockMaxLiftPx,
                        child: _strip(),
                      ),
                      const SizedBox(height: CarinaSpacing.xs),
                      _meta(colors),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _strip() => NotificationListener<ScrollNotification>(
    onNotification: (_) {
      _resetAutoDismiss();
      return false;
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: _onTapUp,
      child: Listener(
        onPointerDown: _onPointerActive,
        onPointerMove: _onPointerActive,
        onPointerUp: _onPointerRelease,
        onPointerCancel: _onPointerRelease,
        child: PageDockStrip(
          scrollController: _scrollController,
          unitCount: widget.unitCount,
          currentUnitIndex: widget.currentUnitIndex,
          thumbnails: _thumbnails,
          pointerDx: _pointerPosition?.dx,
          animation: _animation,
        ),
      ),
    ),
  );

  /// The dock's only screen-reader affordance: the thumbnails themselves are
  /// decoration, so this strip carries the position.
  Widget _meta(CarinaColorScheme colors) {
    final current = widget.currentUnitIndex + 1;
    return Semantics(
      label: context.carinaL10n.viewerUnitOfUnits(current, widget.unitCount),
      child: ExcludeSemantics(
        child: Text(
          '$current / ${widget.unitCount}',
          style: CarinaTypography.caption1.copyWith(color: colors.label),
        ),
      ),
    );
  }

  void _onTapUp(TapUpDetails details) {
    _autoDismissTimer?.cancel();
    widget.onUnitSelected(
      pageDockVisualIndexAt(
        tapX: details.localPosition.dx,
        scrollOffset: _scrollOffset,
        currentUnitIndex: widget.currentUnitIndex,
        itemCount: widget.unitCount,
        startPadding: CarinaSpacing.md,
        thumbWidth: PageDockStrip.thumbWidth,
        stride: PageDockStrip.stride,
      ),
    );
  }

  void _onThumbnail(PageThumbnail thumbnail) {
    // The app can finish a thumbnail after a selection has disposed the dock.
    if (!mounted) return;
    setState(() => _thumbnails[thumbnail.unitIndex] = thumbnail.path);
  }

  void _onPointerActive(PointerEvent event) {
    // The finger can keep moving after a tap has navigated away and disposed
    // the dock; ignore those late events.
    if (!mounted) return;
    _resetAutoDismiss();
    setState(() => _pointerPosition = event.localPosition);
  }

  void _onPointerRelease(PointerEvent event) {
    if (!mounted || _pointerPosition == null) return;
    setState(() => _pointerPosition = null);
  }

  void _resetAutoDismiss() {
    _autoDismissTimer?.cancel();
    if (widget.autoDismissAfter <= Duration.zero) return;
    _autoDismissTimer = Timer(widget.autoDismissAfter, _dismiss);
  }

  void _dismiss() {
    _autoDismissTimer?.cancel();
    widget.onDismiss();
  }

  void _centerCurrentUnit({bool animate = false}) {
    if (!_scrollController.hasClients) return;
    const itemWidth = PageDockStrip.stride;
    final viewport = _scrollController.position.viewportDimension;
    final target =
        (widget.currentUnitIndex * itemWidth) -
        (viewport / 2) +
        (itemWidth / 2);
    final clamped = target.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    if (animate) {
      unawaited(
        _scrollController.animateTo(
          clamped,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      _scrollController.jumpTo(clamped);
    }
  }

  /// Publishes how much of the window's bottom edge the dock occupies, so a
  /// toast raised over an open dock clears it. See
  /// `docs/03-design-system/bottom-edge-contract.md`.
  void _publishHeight() {
    if (!mounted) return;
    final box = _surfaceKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    CarinaBottomDock.instance.value =
        box.size.height +
        _dockBottomInset +
        MediaQuery.paddingOf(context).bottom;
  }
}
