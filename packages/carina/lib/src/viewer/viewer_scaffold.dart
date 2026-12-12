import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../design_system/components/bottom_sheet.dart';
import 'viewer_chrome_controller.dart';
import 'viewer_controls_overlay.dart';
import 'viewer_navigator.dart';
import 'viewer_slots.dart';

/// Reports a tap the renderer did not consume, in surface-local coordinates.
typedef ViewerTapReporter = void Function(Offset localPosition);

/// Builds the app's renderer.
///
/// [reportTap] is how a platform-view renderer hands carina the taps it
/// ignored; a pure-Flutter renderer may ignore it and let the surface's own
/// hit test do the work.
typedef ViewerRendererBuilder =
    Widget Function(BuildContext context, ViewerTapReporter reportTap);

/// One item on screen: the app's renderer, carina's chrome over it, and the
/// surfaces the chrome opens.
class ViewerScaffold extends StatefulWidget {
  /// Shows [renderer] under the chrome for [navigator].
  const ViewerScaffold({
    required this.title,
    required this.navigator,
    required this.renderer,
    required this.onClose,
    super.key,
    this.slots = const ViewerSlots(),
    this.autoHideAfter = const Duration(seconds: 5),
  });

  /// Name of the item on screen, already localized by the app.
  final String title;

  /// The renderer carina drives.
  final ViewerNavigator navigator;

  /// Builds the content surface.
  final ViewerRendererBuilder renderer;

  /// Invoked by the close affordance. The app decides what closing means —
  /// saving, prompting, popping the route.
  final VoidCallback onClose;

  /// The app-supplied surfaces the chrome opens.
  final ViewerSlots slots;

  /// How long the bars stay up after the last interaction.
  final Duration autoHideAfter;

  @override
  State<ViewerScaffold> createState() => _ViewerScaffoldState();
}

class _ViewerScaffoldState extends State<ViewerScaffold> {
  final GlobalKey _surfaceKey = GlobalKey();
  late final ViewerChromeController _chrome;
  StreamSubscription<ViewerPosition>? _positions;
  ViewerPosition? _position;
  bool _dockVisible = false;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    _chrome = ViewerChromeController(
      onStateChanged: _rebuild,
      autoHideAfter: widget.autoHideAfter,
    );
    _position = widget.navigator.position;
    _positions = widget.navigator.positions.listen((position) {
      if (!mounted) return;
      setState(() => _position = position);
    });
  }

  @override
  void dispose() {
    unawaited(_positions?.cancel());
    _chrome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Stack(
        children: [
          // SizedBox.expand changes no layout for a renderer that already
          // fills its box. It exists to give the key a render object
          // coincident with the content, so the tap filter converts the
          // renderer's coordinates against the content itself.
          SizedBox.expand(
            key: _surfaceKey,
            child: widget.renderer(context, _handleReportedTap),
          ),
          ViewerControlsOverlay(
            visible: _chrome.isVisible,
            canAcceptTaps: _chrome.canAcceptTaps,
            title: widget.title,
            navigator: widget.navigator,
            position: _position,
            slots: widget.slots,
            onClose: widget.onClose,
            onSettingsTap: _openSettings,
            onContentsTap: _openContents,
            onInteraction: _chrome.resetAutoHideTimer,
            settingsActive: _settingsOpen,
          ),
          if (_dockVisible && widget.slots.pageDock != null)
            widget.slots.pageDock!(context, _dismissDock),
        ],
      ),
    ),
  );

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _handleReportedTap(Offset position) {
    if (!mounted) return;
    if (_tapHitSurface(position)) _chrome.handleTap();
  }

  /// Whether [position], reported in surface-local coordinates, belongs to the
  /// content rather than to something painted over it.
  ///
  /// Runs the real hit test against the live render view, so the answer
  /// follows whatever is actually on screen: the bars while they are visible,
  /// nothing while `IgnorePointer` has them switched off.
  bool _tapHitSurface(Offset position) {
    final surface =
        _surfaceKey.currentContext?.findRenderObject() as RenderBox?;
    if (surface == null || !surface.hasSize) return false;
    final hit = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      hit,
      surface.localToGlobal(position),
      View.of(context).viewId,
    );
    return hit.path.any((entry) => entry.target == surface);
  }

  Future<void> _openSettings() async {
    final settings = widget.slots.settingsSheet;
    if (settings == null) return;
    _chrome.resetAutoHideTimer();
    setState(() => _settingsOpen = true);
    await CarinaBottomSheet.show<void>(
      context: context,
      builder: (scrollController) => settings(context, scrollController),
    );
    if (!mounted) return;
    setState(() => _settingsOpen = false);
    _chrome.resetAutoHideTimer();
  }

  /// Where the dock and the sheet diverge — the generic form of the donor's
  /// per-format branch. Carina branches on which slot the app filled, never
  /// on a format name.
  void _openContents() {
    _chrome.resetAutoHideTimer();
    if (widget.slots.pageDock != null) {
      setState(() => _dockVisible = true);
      return;
    }
    final contents = widget.slots.contentsSheet;
    if (contents == null) return;
    unawaited(
      CarinaBottomSheet.show<void>(
        context: context,
        // A contents list is the one sheet a reader pulls to full height, so
        // it opens taller and drags further than the sheet defaults.
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        builder: (scrollController) => contents(context, scrollController),
      ),
    );
  }

  void _dismissDock() {
    if (!_dockVisible) return;
    setState(() => _dockVisible = false);
    _chrome.resetAutoHideTimer();
  }
}
