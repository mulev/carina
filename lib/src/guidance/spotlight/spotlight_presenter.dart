import 'package:flutter/widgets.dart';

import '../guidance_lesson.dart';
import '../guidance_presenter.dart';
import 'guidance_spotlight.dart';
import 'spotlight_step.dart';

/// Presents a lesson as a spotlight sequence.
///
/// [stepsFor] is the app's: carina knows a sequence has steps, not what they
/// point at. Walking the sequence to its end is the completed exit; leaving
/// it is the dismiss exit. Both spend the lesson — they differ in what the
/// user did to reach them, not in what the ledger keeps.
class SpotlightPresenter implements GuidancePresenter {
  /// A presenter that expands every lesson through [stepsFor].
  const SpotlightPresenter({required this.stepsFor, this.annotationStyle});

  /// What this lesson expands to, decided by the app.
  final List<SpotlightStep> Function(GuidanceLesson lesson) stepsFor;

  /// The face every sentence is drawn in, or null for carina's own.
  final TextStyle? annotationStyle;

  @override
  Widget build(BuildContext context, GuidancePresentation presentation) =>
      GuidanceSpotlight(
        steps: stepsFor(presentation.lesson),
        annotationStyle: annotationStyle,
        onComplete: presentation.onCompleted,
        onSkip: presentation.onDismiss,
      );
}
