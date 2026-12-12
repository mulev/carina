import 'dart:async';

import 'package:flutter/material.dart';

import '../../design_system/theme/typography.dart';
import '../../l10n/carina_l10n_context.dart';
import 'hand_drawn_arrow_painter.dart';
import 'spotlight_annotation.dart';
import 'spotlight_chrome.dart';
import 'spotlight_layout.dart';
import 'spotlight_painter.dart';
import 'spotlight_step.dart';

/// How dark the backdrop is behind a spotlit target.
const double _tintOpacity = 0.72;

/// Walks a user through [GuidanceSpotlight.steps], one lit target at a time.
///
/// The loud renderer: it dims the screen, cuts a hole over the thing it is
/// talking about, and will not let a tap through anywhere else. A sequence an
/// app wants seen once, on a first open, wants this one.
///
/// Drop it into a [Stack] over the screen it explains. Every target is a
/// [GlobalKey] on a widget of that screen, so the holes land on the real
/// controls rather than on a picture of them.
class GuidanceSpotlight extends StatefulWidget {
  /// A sequence over [steps], ending in [onComplete] or [onSkip].
  const GuidanceSpotlight({
    required this.steps,
    required this.onComplete,
    required this.onSkip,
    super.key,
    this.annotationStyle,
    this.skipLabel,
    this.onStepChanged,
    this.skipButtonTopOffset,
    this.onGoBack,
  });

  /// The steps, in the order they are walked.
  final List<SpotlightStep> steps;

  /// The user reached the end of the sequence.
  final VoidCallback onComplete;

  /// The user left without finishing.
  final VoidCallback onSkip;

  /// The face every sentence is drawn in.
  ///
  /// Defaults to `CarinaTypography.title3` in white, on the tint. An app that
  /// wants a handwritten face passes its own — carina takes no font
  /// dependency.
  final TextStyle? annotationStyle;

  /// The word for leaving. Defaults to carina's own.
  final String? skipLabel;

  /// Called with the new index whenever the step changes.
  final ValueChanged<int>? onStepChanged;

  /// Top edge of the skip control. Defaults to the status bar's height.
  final double? skipButtonTopOffset;

  /// Called when the user goes back from the first step.
  ///
  /// When supplied, the back affordance is live on step 0 too: a sequence
  /// that follows another sequence returns to it.
  final VoidCallback? onGoBack;

  @override
  State<GuidanceSpotlight> createState() => _GuidanceSpotlightState();
}

class _GuidanceSpotlightState extends State<GuidanceSpotlight> {
  int _currentStep = 0;
  Timer? _positionTimer;
  bool _positionSettled = true;

  SpotlightStep get _step =>
      widget.steps[_currentStep.clamp(0, widget.steps.length - 1)];

  bool get _isFirstStep => _currentStep == 0;
  bool get _isLastStep => _currentStep >= widget.steps.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _step.onActivated?.call();
    });
    _schedulePositionRefresh();
  }

  @override
  void didUpdateWidget(GuidanceSpotlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentStep >= widget.steps.length) {
      _currentStep = widget.steps.length - 1;
    }
  }

  @override
  void dispose() {
    _positionTimer?.cancel();
    super.dispose();
  }

  /// Re-reads the target's position after a delay.
  ///
  /// A target measured during a build can be stale, and an app animating a
  /// control into place — a control expanding over 200ms — would otherwise be
  /// lit where it used to be.
  void _schedulePositionRefresh() {
    _positionTimer?.cancel();
    _positionTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _positionSettled = true);
    });
  }

  void _goForward() {
    if (_isLastStep) {
      widget.onComplete();
      return;
    }
    _step.onDeactivated?.call();
    setState(() {
      _currentStep++;
      _positionSettled = false;
    });
    _step.onActivated?.call();
    widget.onStepChanged?.call(_currentStep);
    _schedulePositionRefresh();
  }

  void _goBack() {
    if (_isFirstStep) {
      widget.onGoBack?.call();
      return;
    }
    _step.onDeactivated?.call();
    setState(() {
      _currentStep--;
      _positionSettled = false;
    });
    _step.onActivated?.call();
    widget.onStepChanged?.call(_currentStep);
    _schedulePositionRefresh();
  }

  void _onSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -200) {
      _goForward();
    } else if (velocity > 200) {
      _goBack();
    }
  }

  /// Screen rect of the widget [key] is attached to, or null when it is not
  /// laid out yet.
  Rect? _boundsFor(GlobalKey? key) {
    final renderObject = key?.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    return renderObject.localToGlobal(Offset.zero) & renderObject.size;
  }

  @override
  Widget build(BuildContext context) {
    final step = _step;
    final targetBounds = _boundsFor(step.targetKey);
    final center = targetBounds?.center ?? Offset.zero;
    if (center == Offset.zero) {
      // The target is not laid out yet — mounted in the same frame as this
      // sequence, most often. Ask again once this frame is done. komiro
      // printed a line here on every such frame; a state one frame wide is
      // not worth a log on a release device.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }

    final metrics = SpotlightLayout.of(
      step: step,
      screenSize: MediaQuery.sizeOf(context),
      targetBounds: targetBounds,
      secondaryTargetBounds: _boundsFor(step.secondaryTargetKey),
      settled: _positionSettled,
    );
    final annotationStyle =
        widget.annotationStyle ??
        CarinaTypography.title3.copyWith(color: Colors.white);

    return Stack(
      children: [
        _backdrop(center, metrics),
        if (step.showSpotlight && center != Offset.zero && !metrics.settling)
          _tapTarget(
            metrics.paddedRect ??
                Rect.fromCircle(center: center, radius: step.spotlightRadius),
          ),
        if (metrics.secondaryPaddedRect != null && !metrics.settling)
          _tapTarget(metrics.secondaryPaddedRect!),
        if (step.showArrow && center != Offset.zero && !metrics.settling)
          _arrowLayer(metrics),
        if (step.customContent != null)
          Positioned.fill(child: IgnorePointer(child: step.customContent!)),
        if (!metrics.settling) _annotation(metrics, annotationStyle),
        SpotlightChrome(
          skipLabel: widget.skipLabel ?? context.carinaL10n.guidanceSkip,
          skipStyle: annotationStyle,
          onSkip: widget.onSkip,
          onForward: _goForward,
          onBack: _goBack,
          showBack: !_isFirstStep || widget.onGoBack != null,
          arrowVerticalFraction: step.navArrowVerticalPosition,
          skipTopOffset: widget.skipButtonTopOffset,
        ),
      ],
    );
  }

  /// The tint, and the swipe the step may recognise on it.
  ///
  /// With no hole cut, a tap anywhere on it advances; with one, the backdrop
  /// swallows the tap instead, so a stray press cannot act on the screen
  /// underneath.
  Widget _backdrop(Offset center, SpotlightMetrics metrics) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _step.showSpotlight ? () {} : _goForward,
    onHorizontalDragEnd: _step.recognizeSwipe ? _onSwipe : null,
    child: CustomPaint(
      size: metrics.screenSize,
      painter: SpotlightPainter(
        center: center,
        radius: _step.spotlightRadius,
        tintOpacity: _tintOpacity,
        cutoutRRect: metrics.cutoutRRect,
        noCutout: metrics.settling || !_step.showSpotlight,
        extraCutouts: metrics.secondaryCutoutRRect == null
            ? null
            : [metrics.secondaryCutoutRRect!],
      ),
    ),
  );

  /// The lit area itself: tapping what the step is talking about advances it.
  Widget _tapTarget(Rect rect) => Positioned.fromRect(
    rect: rect,
    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _goForward),
  );

  Widget _arrowLayer(SpotlightMetrics metrics) => Positioned.fill(
    child: IgnorePointer(
      child: CustomPaint(
        painter: HandDrawnArrowPainter(
          start: metrics.arrowStart,
          end: metrics.arrowEnd,
          color: Colors.white,
          flipCurve: _step.arrowFlipCurve,
        ),
      ),
    ),
  );

  Widget _annotation(SpotlightMetrics metrics, TextStyle style) => Positioned(
    left: metrics.annotationLeft,
    right: metrics.annotationRight,
    top: metrics.annotationTop,
    child: IgnorePointer(
      child: SpotlightAnnotation(
        text: _step.annotationText,
        annotationStyle: style,
        textAlign: switch (_step.annotationAlignment) {
          SpotlightAnnotationAlignment.center => TextAlign.center,
          SpotlightAnnotationAlignment.end => TextAlign.end,
          SpotlightAnnotationAlignment.start => TextAlign.start,
        },
      ),
    ),
  );
}
