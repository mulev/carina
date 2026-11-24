import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';

/// A presenter that keeps the last presentation it was handed and renders a
/// bare stand-in for it.
///
/// Replaces the donor's `DSTipNote` expectations: what 25a's suite is about is
/// which lesson the host resolved and what it measured, never how a renderer
/// draws it. The two shipped renderers have their own suites.
class RecordingPresenter implements GuidancePresenter {
  /// The presentation on screen right now, or null before the first build.
  GuidancePresentation? last;

  @override
  Widget build(BuildContext context, GuidancePresentation presentation) {
    last = presentation;
    return StubPresentation(presentation: presentation);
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
