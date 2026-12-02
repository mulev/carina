import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design_system/components/toast_offsets.dart';
import '../utils/carina_logger.dart';
import 'guidance_context.dart';
import 'guidance_engine.dart';
import 'guidance_lesson.dart';
import 'guidance_presenter.dart';
import 'guidance_surface.dart';
import 'note/inline_note_presenter.dart';

/// Renders whichever lesson [GuidanceHost.engine] allows on
/// [GuidanceHost.surface], or nothing at all.
///
/// Drop it into a screen's [Stack]. It asks once, on mount, counts the offer
/// only after the presentation has been given a frame — so a refusal costs
/// nothing — and banks the lesson itself on either banking exit: the user
/// closing it on purpose, or using the control it points at while it stands.
///
/// It paints only what the presenter returns: the rest of the box stays
/// transparent to hit testing, so a lesson explains a screen without taking
/// it over.
///
/// **The caller passes what it knows; the host measures what it was given.**
/// [GuidanceHost.obstructions] carries what the call site can see and this
/// widget cannot — the system insets. The host takes the larger of that and
/// `CarinaBottomDock` on the bottom edge, **never their sum:** the dock's
/// value is measured from the window's bottom and already spans any system
/// inset the docked surface paints through, so adding them double-counts the
/// inset and leaves a nav-bar-sized gap. Taking the max per edge also means
/// the caller's value is a floor rather than a ceiling, so a dock the host
/// cannot see stays reserved.
///
/// **Everything the presenter is handed is in this host's own box.** Both
/// claims above are declared against the window's edges, so the host reduces
/// each by however much of it falls outside its box, and resolves the target
/// relative to the box as well. A host that owns the window converts by
/// zero, which is why the rule went unstated for as long as every host did.
/// A host that does not — one in a bottom sheet, a pane, a dialog — is a
/// supported mount rather than a mis-mount, and a sheet still sliding in is
/// the case that forces it: box-relative geometry is the only kind that does
/// not move while the surface carrying it does. What is still measured
/// against the window is whether the painted card reached it at all; a card
/// that missed is logged, records nothing, and leaves the lesson available.
class GuidanceHost extends StatefulWidget {
  /// A host binding [surface] to [engine], drawing through [presenter].
  const GuidanceHost({
    required this.engine,
    required this.surface,
    this.presenter = const InlineNotePresenter(),
    super.key,
    this.anchorFor,
    this.onShown,
    this.guidanceContext = const GuidanceContext(),
    this.obstructions = EdgeInsets.zero,
    this.reofferOn,
    this.onCleared,
    this.anchorVisible,
  });

  /// Who decides whether there is anything to teach here.
  final GuidanceEngine engine;

  /// The surface this host speaks for.
  final GuidanceSurface surface;

  /// How a lesson is drawn. The inline note unless the app says otherwise:
  /// it is what a screen with no opinion wants, and the spotlight is the
  /// deliberate exception.
  final GuidancePresenter presenter;

  /// The widget the presentation points at, per lesson.
  ///
  /// A surface that hosts more than one lesson points at a different control
  /// for each. A null return is a wiring defect: nothing is shown and no
  /// offer is counted.
  final GlobalKey? Function(GuidanceLesson lesson)? anchorFor;

  /// Called once a lesson is on screen.
  ///
  /// A screen that hides its own chrome on a timer holds it here, so the
  /// control a lesson points at stays put for as long as the lesson stands.
  final void Function(GuidanceLesson lesson)? onShown;

  /// What the call site knows that the app root cannot.
  final GuidanceContext guidanceContext;

  /// Space the presentation may not render into: the system insets, and
  /// nothing else — the host measures docked content itself.
  final EdgeInsets obstructions;

  /// Ticks when the behaviour an earned lesson waits for has moved.
  ///
  /// Without it a lesson earned mid-session would wait for the next open of
  /// this screen: the host asks the engine once, on mount.
  final Listenable? reofferOn;

  /// Called whenever a presentation leaves the screen, whichever exit took
  /// it down — dismissed, completed, withdrawn by a re-arm, or the host
  /// disposed.
  ///
  /// It fires from [State.dispose] too, so a consumer may not call back into
  /// this host — read it as "there is nothing on screen any more", nothing
  /// else.
  final VoidCallback? onCleared;

  /// Whether the surface carrying the target is on screen.
  ///
  /// While a presentation stands and this turns false, the user has put that
  /// surface away themselves — which is the lesson landing, not an
  /// interruption — so it takes the dismissed exit and comes down. Nothing
  /// happens when it turns true: revealing a surface is not an answer.
  ///
  /// **Pass the same notifier to [reofferOn].** With nothing standing, the
  /// host refuses to ask at all while this is false and schedules no retry of
  /// its own, so the ask that follows the surface coming back has to arrive
  /// as a [reofferOn] tick.
  final ValueListenable<bool>? anchorVisible;

  @override
  State<GuidanceHost> createState() => _GuidanceHostState();
}

class _GuidanceHostState extends State<GuidanceHost>
    with WidgetsBindingObserver {
  GuidanceLesson? _lesson;
  Rect? _target;

  /// The box the presenter paints. Null while nothing is on screen.
  ///
  /// It is what [_paintedBoxIsVisible] measures: the card the user would
  /// have seen, never the full-window wrapper [build] puts around it.
  GlobalKey? _paintedKey;

  /// Whether what is on screen has already banked its lesson, so a second
  /// banking exit reaching it does not write the row twice.
  bool _taught = false;

  /// True while an ask is in flight, so a second tick cannot start another.
  bool _offering = false;

  /// Whether a geometry check is already in flight, so one chain of them
  /// runs however many rebuilds land while one is pending — an ancestor that
  /// rebuilds every frame would otherwise start a chain per frame.
  bool _checkingTheBox = false;

  /// Whether the engine kept the record for what is on screen. A re-arm that
  /// raced the confirm withdrew it, and banking a lesson the ledger never
  /// counted as offered would close one nobody read.
  bool _recorded = false;

  /// Bumped by every re-arm. An ask that started under an older epoch was
  /// answered against a ledger that no longer exists.
  int _epoch = 0;

  /// The engine inhibitors' change signals, merged. Bound for the life of
  /// one engine, so a reason not to teach going quiet reaches this host
  /// without any counter moving.
  late Listenable _inhibitorChanges;

  /// Whether any engine inhibitor was active when one of them last spoke.
  bool _inhibited = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.reofferOn?.addListener(_reoffer);
    widget.anchorVisible?.addListener(_onAnchorVisibilityChanged);
    widget.engine.rearmed.addListener(_rearm);
    widget.engine.tracker.featureUsed.addListener(_featureUsed);
    CarinaBottomDock.instance.addListener(_remeasure);
    _bindInhibitors();
    unawaited(_offer());
  }

  @override
  void didUpdateWidget(GuidanceHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.rearmed.removeListener(_rearm);
      widget.engine.rearmed.addListener(_rearm);
      oldWidget.engine.tracker.featureUsed.removeListener(_featureUsed);
      widget.engine.tracker.featureUsed.addListener(_featureUsed);
      _unbindInhibitors();
      _bindInhibitors();
    }
    if (oldWidget.reofferOn != widget.reofferOn) {
      oldWidget.reofferOn?.removeListener(_reoffer);
      widget.reofferOn?.addListener(_reoffer);
    }
    if (oldWidget.anchorVisible != widget.anchorVisible) {
      oldWidget.anchorVisible?.removeListener(_onAnchorVisibilityChanged);
      widget.anchorVisible?.addListener(_onAnchorVisibilityChanged);
    }
  }

  @override
  void dispose() {
    widget.reofferOn?.removeListener(_reoffer);
    widget.anchorVisible?.removeListener(_onAnchorVisibilityChanged);
    widget.engine.rearmed.removeListener(_rearm);
    widget.engine.tracker.featureUsed.removeListener(_featureUsed);
    CarinaBottomDock.instance.removeListener(_remeasure);
    _unbindInhibitors();
    // Interrupted: the lesson goes with the screen. Nothing is banked and
    // nothing is reported — the offer counted at paint is the whole record —
    // and the second offer the cap allows is reachable on the next open of
    // this screen.
    //
    // `onCleared` still fires. It is this host's promise that everything
    // which reaches the screen produces exactly one clear.
    if (_lesson != null) widget.onCleared?.call();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The window itself moved: a rotation or a resize. Without this the
  /// presentation would keep pointing at where its target used to be, inside
  /// bounds that have since moved.
  @override
  void didChangeMetrics() => _remeasure();

  @override
  Widget build(BuildContext context) {
    final lesson = _lesson;
    final target = _target;
    final paintedKey = _paintedKey;
    // Expanded rather than shrunk: the measurement below reads this widget's
    // own box as the last frame laid it out, and the first such frame is one
    // in which there was nothing to render. A host that collapsed to nothing
    // first would report the whole window as a gap. Empty and childless, so
    // it still absorbs no hit test.
    if (lesson == null || target == null || paintedKey == null) {
      return const SizedBox.expand();
    }

    // Measured here rather than held: this host's box can move under a
    // standing presentation with nothing to announce it, and a value taken
    // once at `_show` would then be wrong for every frame after the move.
    // It reads the box as the last frame laid it out, and the check it arms
    // below keeps the lag at that one frame.
    final obstructions = _obstructionsNow();
    _rebuildWhenTheBoxMoves(obstructions);

    // A host may sit beside a Scaffold rather than in it. Outside a Material,
    // text inherits WidgetsApp's yellow double-underline fallback style.
    return Material(
      type: MaterialType.transparency,
      child: widget.presenter.build(
        context,
        GuidancePresentation(
          lesson: lesson,
          target: target,
          obstructions: obstructions,
          paintedKey: paintedKey,
          onDismiss: () => _dismissDeliberately(lesson),
          onCompleted: () => _complete(lesson),
        ),
      ),
    );
  }

  /// Asks again, now that a counter has moved.
  ///
  /// A presentation already on screen keeps its place: replacing one the user
  /// is reading is its own rudeness, and one host per surface is what
  /// guarantees that.
  ///
  /// Asked after the frame, not on the tick. A tick and the screen fact it
  /// changed arrive in that order — the notifier fires from the setter, the
  /// rebuild carrying the new [GuidanceHost.guidanceContext] lands with the
  /// next frame — so asking on the tick answers against the previous frame's
  /// screen.
  void _reoffer() {
    if (_lesson != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _lesson != null) return;
      unawaited(_offer());
    });
    // A tick that changes no pixels schedules no frame, and the callback
    // above would then wait for an unrelated one.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Binds the engine's inhibitors, recording what they say right now so the
  /// first tick can be read as a transition rather than as a fact.
  ///
  /// [GuidanceContext.inhibitors] is deliberately left out: a context
  /// inhibitor is owned by the screen that built it and arrives rebuilt on
  /// every ask, so binding it would re-register per build. The engine still
  /// consults it on every ask.
  void _bindInhibitors() {
    _inhibited = _anyInhibitorActive;
    _inhibitorChanges = Listenable.merge([
      for (final inhibitor in widget.engine.inhibitors) inhibitor.changes,
    ])..addListener(_inhibitorsChanged);
  }

  void _unbindInhibitors() =>
      _inhibitorChanges.removeListener(_inhibitorsChanged);

  bool get _anyInhibitorActive =>
      widget.engine.inhibitors.any((inhibitor) => inhibitor.isActive);

  /// An engine inhibitor announced that its answer may have moved.
  ///
  /// Only the edge to "none active" is an ask. A playback session notifies
  /// on every position update, so asking per tick would be a store
  /// round-trip and a forced frame per tick, on every mounted host, for as
  /// long as audio runs. Gating on "was inhibited, is not now" makes it one
  /// ask per stop.
  ///
  /// It asks through [_reoffer], which carries the frame-ordering rule and
  /// the rule that a presentation already standing keeps its place.
  void _inhibitorsChanged() {
    final inhibited = _anyInhibitorActive;
    if (inhibited == _inhibited) return;
    _inhibited = inhibited;
    if (!inhibited) _reoffer();
  }

  /// Starts over after a re-arm. Whatever is on screen was chosen against a
  /// ledger that no longer exists, and the engine now has an answer it did
  /// not have a moment ago.
  ///
  /// It comes down without banking the lesson: the product withdrew it, the
  /// user did not.
  void _rearm() {
    _epoch++;
    _clear();
    unawaited(_offer());
  }

  /// Re-aims the presentation after the bounds move.
  ///
  /// Two things move them, and only one of them is a window event. A rotation
  /// or a resize arrives as [didChangeMetrics]; docked app content mounting
  /// or unmounting beneath this host is an app-layout change that fires no
  /// metrics callback at all, and [CarinaBottomDock] is the only signal for
  /// it. Either can move the anchor relative to this host's box, which is the
  /// frame of reference the target is expressed in.
  void _remeasure() {
    final lesson = _lesson;
    if (lesson == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _lesson != lesson) return;
      // A target that stopped resolving mid-lesson leaves the presentation
      // where it is: the user is reading it, and the anchor coming back is
      // one frame away.
      final target = _resolveTarget(lesson) ?? _target;
      if (target == _target) return;
      setState(() => _target = target);
    });
    // Same reason `_reoffer` does this: a tick that changes no pixels
    // schedules no frame.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Rebuilds the frame after this host's box stops agreeing with
  /// [measured], so what the presentation holds is never further behind the
  /// box it is laid out in than that one frame.
  ///
  /// Nothing announces such a move. A sheet dragged to full height resizes
  /// this box and a route sliding in translates it, and neither rebuilds
  /// this host — [DraggableScrollableSheet] hands its builder's subtree back
  /// unchanged, and a modal route re-positions that subtree through a layout
  /// delegate — so neither reaches [didChangeMetrics] or [CarinaBottomDock].
  /// Exactly one check is in flight: it re-arms itself while the box holds
  /// still, and hands the re-arm to the build it asks for when the box has
  /// moved. That costs one measurement per frame the app was already
  /// drawing, and only while a lesson is on screen.
  void _rebuildWhenTheBoxMoves(EdgeInsets measured) {
    if (_checkingTheBox) return;
    _checkingTheBox = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkingTheBox = false;
      if (!mounted || _lesson == null) return;
      if (_obstructionsNow() == measured) {
        _rebuildWhenTheBoxMoves(measured);
        return;
      }
      // Nothing to carry over: the build this asks for measures the box
      // itself, and arms the next check with what it found.
      setState(() {});
    });
  }

  /// Asks the engine, at most one ask in flight.
  ///
  /// The guard is load-bearing once [GuidanceHost.reofferOn] exists: two
  /// counters ticking inside one store round-trip would otherwise both find
  /// the lesson eligible and both report it shown.
  Future<void> _offer() async {
    // The surface carrying the target is away, so every answer the engine
    // could give is a refusal, and one that got through would point at
    // controls the user cannot see.
    //
    // Before `_offering` is claimed: a skipped ask must not be able to turn
    // away the real one that follows the surface coming back.
    if (widget.anchorVisible?.value == false) return;
    if (_offering) return;
    _offering = true;
    final epoch = _epoch;
    try {
      final lesson = await widget.engine.candidateFor(
        widget.surface,
        context: widget.guidanceContext,
      );
      // A re-arm landed while the engine was answering: this answer was
      // decided against a ledger the reset has since erased, so showing it
      // would put up something the re-arm is about to withdraw.
      if (epoch != _epoch) return;
      if (lesson == null || !mounted) return;
      if (!_show(lesson)) return;
      final painted = await _reachedAFrame();
      // Anything that moved during that frame owns the screen now: a
      // re-arm, a dismissal, an unmount. None of them wants this write.
      if (!mounted || epoch != _epoch || _lesson != lesson) return;
      if (!painted) {
        CarinaLogger.warning(
          '${lesson.id} produced no visible box on ${widget.surface.id}; '
          'nothing was recorded, so the lesson is still available',
          channel: 'Guidance',
        );
        // `_recorded` stays false, so `_bank` refuses both exits. The clear
        // fires `onCleared` exactly once, releasing anything the caller is
        // holding off `onShown`.
        _clear();
        return;
      }
      // After it is on screen, which is what the offer row claims.
      _recorded = await widget.engine.markShown(lesson);
    } on Object catch (error, stackTrace) {
      // A lesson is never worth taking a screen down for.
      CarinaLogger.error(
        'Could not offer a lesson on ${widget.surface.id}',
        channel: 'Guidance',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _offering = false;
      // The re-arm's own ask was turned away by the guard above while this
      // one was in flight. Run it now that the flight is over.
      if (epoch != _epoch && mounted) unawaited(_offer());
    }
  }

  /// Resolves on the frame after the presentation mounted, with whether the
  /// box its presenter painted reached that frame.
  Future<bool> _reachedAFrame() {
    final completer = Completer<bool>();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => completer.complete(mounted && _paintedBoxIsVisible()),
    );
    // A presentation that changed no pixels schedules no frame, and the
    // callback above would then wait for an unrelated one. Same reason
    // `_reoffer` does this.
    WidgetsBinding.instance.ensureVisualUpdate();
    return completer.future;
  }

  /// Whether the presenter's own box has a non-empty size inside the window.
  ///
  /// Geometry only, deliberately: the inline note fades in from zero
  /// opacity, so an opacity test would refuse every correctly-drawn note on
  /// its first frame. What this closes is the hole the ledger cannot see — a
  /// presentation that was mounted, measured nothing, then spent a lesson.
  bool _paintedBoxIsVisible() {
    final box = _paintedKey?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    if (box.size.isEmpty) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return rect.overlaps(Offset.zero & MediaQuery.sizeOf(context));
  }

  /// Puts [lesson] on screen, or reports that it could not.
  bool _show(GuidanceLesson lesson) {
    final target = _resolveTarget(lesson);
    if (target == null) {
      // Every lesson points at one control on the surface it belongs to, so
      // this is a catalog or anchor-wiring defect rather than a state a user
      // can reach.
      assert(
        false,
        'Lesson ${lesson.id} declares no anchor on ${widget.surface.id}',
      );
      // Unreachable while asserts are live, which is every test run: the line
      // above throws first. It is here for a release build, where the assert
      // is stripped and this warning is the only trace a lesson went missing.
      // coverage:ignore-start
      CarinaLogger.warning(
        '${lesson.id} has no resolvable anchor on ${widget.surface.id}; '
        'nothing was shown',
        channel: 'Guidance',
      );
      // coverage:ignore-end
      return false;
    }
    // Cleared before the confirm comes back: a tap in that gap belongs to
    // this lesson, not to whatever the last one was recorded as.
    _recorded = false;
    _taught = false;
    setState(() {
      _lesson = lesson;
      // Resolved before the setState: the engine's answer arrives after a
      // frame has been laid out, so the anchor's box is in its final place,
      // which it is not while a build is still running.
      _target = target;
      // One key per shown lesson, never one per build: a fresh key in
      // `build` would re-create the presenter's subtree on every rebuild,
      // resetting a spotlight's step and restarting a note's fade.
      _paintedKey = GlobalKey(debugLabel: 'guidance_painted_${lesson.id}');
    });
    widget.onShown?.call(lesson);
    return true;
  }

  /// Banks the lesson through [bank] — `markTaught` for a dismissal,
  /// `markCompleted` for a completion.
  ///
  /// Guarded by [_recorded]: one whose confirm a re-arm withdrew was never
  /// counted as shown, and teaching it would close a lesson the product just
  /// took off the screen.
  void _bank(
    GuidanceLesson lesson,
    Future<void> Function(GuidanceLesson) bank,
  ) {
    if (_taught || !_recorded) return;
    _taught = true;
    unawaited(bank(lesson));
  }

  /// Completed: the control the lesson points at was used while it stood.
  ///
  /// The null check is the notifier's own empty state — the tracker clears it
  /// on a reset, and nobody ever used null.
  void _featureUsed() {
    final lesson = _lesson;
    final used = widget.engine.tracker.featureUsed.value;
    if (lesson == null || used == null || used != lesson.teaches) return;
    _complete(lesson);
  }

  /// The user did the thing the lesson explained.
  void _complete(GuidanceLesson lesson) {
    _bank(lesson, widget.engine.markCompleted);
    _clear();
  }

  /// The user closed it themselves.
  void _dismissDeliberately(GuidanceLesson lesson) {
    _bank(lesson, widget.engine.markTaught);
    _clear();
  }

  /// Takes the presentation off the screen and reports nothing. Every exit
  /// short of dispose ends here, which is what makes
  /// [GuidanceHost.onCleared] fire exactly once.
  void _clear() {
    if (_lesson == null) return;
    setState(() => _lesson = null);
    widget.onCleared?.call();
  }

  /// The surface carrying the target was put away while the presentation
  /// stood. The user answered by hiding the thing it pointed at, so this
  /// banks the lesson instead of erasing it.
  void _onAnchorVisibilityChanged() {
    if (widget.anchorVisible?.value ?? true) return;
    final lesson = _lesson;
    if (lesson == null) return;
    _dismissDeliberately(lesson);
  }

  /// Rect of the thing being explained, in this host's own box coordinates,
  /// or null when the lesson declares no anchor or its anchor is not laid
  /// out.
  ///
  /// Not the window's coordinates: the presentation is laid out inside this
  /// host's box, so that is the frame it can act on. A surface that animates
  /// in — a sheet sliding up — moves the anchor and the box together, which
  /// makes the rect between them the one that does not move while it does.
  Rect? _resolveTarget(GuidanceLesson lesson) {
    final key = widget.anchorFor?.call(lesson);
    final anchor = key?.currentContext?.findRenderObject();
    if (anchor is! RenderBox || !anchor.hasSize) return null;
    final box = _box;
    // Through the transform rather than by subtracting origins: a scale or a
    // rotation between the two — a dialog route's scale transition, a zoomed
    // pane — leaves an origin delta in the window's space paired with a size
    // in the anchor's. A host with no box yet converts by nothing.
    if (box == null) return anchor.localToGlobal(Offset.zero) & anchor.size;
    return MatrixUtils.transformRect(
      anchor.getTransformTo(box),
      Offset.zero & anchor.size,
    );
  }

  /// This host's own box, once it has one. The presentation is laid out
  /// inside it, so it is the frame every geometry this host hands over is
  /// expressed in — and its absence means a host that has not been laid out,
  /// which converts by nothing.
  RenderBox? get _box {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box : null;
  }

  /// What the caller declared and the dock claim, each reduced by however
  /// much of it falls outside this host's own box.
  ///
  /// The presentation is laid out inside that box, so an inset the box
  /// already clears costs it nothing: a grid that owns the window minus a
  /// mini-player is already short of the player's band, and reserving that
  /// band again would push the note a second player's height up.
  ///
  /// The three bottom claims are maxed, never summed — see the class doc.
  EdgeInsets _obstructionsNow() {
    final declared = widget.obstructions;
    final bottom = math.max(declared.bottom, CarinaBottomDock.instance.value);
    final box = _box;
    if (box == null) return declared.copyWith(bottom: bottom);
    final window = MediaQuery.sizeOf(context);
    final origin = box.localToGlobal(Offset.zero);
    final size = box.size;
    return EdgeInsets.fromLTRB(
      _insetReaching(declared.left, origin.dx),
      _insetReaching(declared.top, origin.dy),
      _insetReaching(declared.right, window.width - origin.dx - size.width),
      _insetReaching(bottom, window.height - origin.dy - size.height),
    );
  }

  /// How far a window-edge [inset] reaches into this host's box, given the
  /// [gap] between that window edge and the box's own.
  ///
  /// A box hanging past the window edge — a sheet still sliding in — has a
  /// negative gap and keeps the whole inset: where that box sits relative to
  /// the window is [_paintedBoxIsVisible]'s question, and placing against a
  /// box that is briefly off screen is the only way a lesson survives the
  /// animation that brought its surface in.
  static double _insetReaching(double inset, double gap) =>
      math.max(0, inset - math.max(0, gap));
}
