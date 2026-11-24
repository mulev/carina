import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../observability/analytics_service.dart';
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
  const SpotlightPresenter({
    required this.stepsFor,
    this.annotationStyle,
    this.analytics,
  });

  /// What this lesson expands to, decided by the app.
  final List<SpotlightStep> Function(GuidanceLesson lesson) stepsFor;

  /// The face every sentence is drawn in, or null for carina's own.
  final TextStyle? annotationStyle;

  /// The analytics slot, or null when the app installed no backend.
  ///
  /// How far through a sequence users get is the one fact the engine cannot
  /// report: it hears that a lesson was offered and how it ended, never what
  /// happened in between.
  final AnalyticsService? analytics;

  @override
  Widget build(BuildContext context, GuidancePresentation presentation) {
    final steps = stepsFor(presentation.lesson);
    return GuidanceSpotlight(
      // The spotlight dims the whole window on purpose, so its own root box
      // is what the user sees.
      key: presentation.paintedKey,
      steps: steps,
      annotationStyle: annotationStyle,
      onComplete: presentation.onCompleted,
      onSkip: presentation.onDismiss,
      onStepChanged: (index) =>
          _reportStep(presentation.lesson, index, steps.length),
    );
  }

  /// Reports one step the user reached. No copy is ever a parameter: a
  /// sentence is app content and may carry a title the user typed.
  void _reportStep(GuidanceLesson lesson, int index, int stepCount) {
    final analytics = this.analytics;
    if (analytics == null) return;
    unawaited(
      analytics.logEvent(
        'guidance_step_viewed',
        parameters: {
          'lesson_id': lesson.id,
          'surface': lesson.surface.id,
          'tier': lesson.tier.value,
          'step_index': index,
          'step_count': stepCount,
        },
      ),
    );
  }
}
