import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';

/// A presenter that keeps the last presentation it was handed and renders a
/// bare stand-in for it.
///
/// Replaces the donor's `DSTipNote` expectations: what 25a's suite is about is
/// which lesson the host resolved and what it measured, never how a renderer
/// draws it. The two shipped renderers have their own suites.
class RecordingPresenter implements GuidancePresenter {
  /// Draws the stub as a real on-screen box, unless told to paint nothing
  /// ([paints]) or to paint where the window is not ([offScreen]).
  RecordingPresenter({this.paints = true, this.offScreen = false});

  /// Whether what it draws has a size at all.
  final bool paints;

  /// Whether what it draws lands outside the window.
  final bool offScreen;

  /// The presentation on screen right now, or null before the first build.
  GuidancePresentation? last;

  @override
  Widget build(BuildContext context, GuidancePresentation presentation) {
    last = presentation;
    // Mounted, keyed and zero-size — the shape a presenter produces when its
    // card never reaches a frame.
    if (!paints) return SizedBox.shrink(key: presentation.paintedKey);
    final painted = StubPresentation(presentation: presentation);
    if (!offScreen) return painted;
    // `localToGlobal` follows the transform, so the painted rect lands well
    // past the bottom of any test window.
    return Transform.translate(offset: const Offset(0, 10000), child: painted);
  }
}

/// What [RecordingPresenter] renders: the lesson's sentence and one control
/// that takes the deliberate-dismissal exit.
class StubPresentation extends StatelessWidget {
  /// Renders [presentation].
  const StubPresentation({required this.presentation, super.key});

  /// The dismiss control, for `tester.tap`.
  static const dismissKey = ValueKey('stub_presentation_dismiss');

  /// What this stand-in was built from.
  final GuidancePresentation presentation;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: GestureDetector(
      key: dismissKey,
      onTap: presentation.onDismiss,
      child: KeyedSubtree(
        key: presentation.paintedKey,
        child: Text(presentation.lesson.copy(context)),
      ),
    ),
  );
}
