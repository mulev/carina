import 'package:flutter/widgets.dart';

import 'guidance_lesson.dart';

/// One lesson, resolved and ready to draw.
///
/// The host answers *which* lesson and *where* its target is; a presenter
/// decides what that looks like. Everything a renderer needs is here, and
/// nothing a renderer should not know is: there is no engine, no ledger and
/// no way to ask for a different lesson.
class GuidancePresentation {
  /// A resolved lesson and its two exits.
  const GuidancePresentation({
    required this.lesson,
    required this.target,
    required this.obstructions,
    required this.onDismiss,
    required this.onCompleted,
  });

  /// What is being taught. Its sentence comes from
  /// [GuidanceLesson.copy], resolved against the renderer's own context.
  final GuidanceLesson lesson;

  /// Screen rect of the thing being explained.
  final Rect target;

  /// Space the presentation may not render into — system insets and docked
  /// app content, already measured by the host.
  final EdgeInsets obstructions;

  /// The user closed it on purpose. Spends the lesson.
  final VoidCallback onDismiss;

  /// The user did the thing it was explaining. Spends the lesson.
  final VoidCallback onCompleted;
}

/// How a lesson is drawn. Carina ships two; an app may ship a third.
abstract interface class GuidancePresenter {
  /// Builds the presentation. Called from the host's own `build`, so it runs
  /// again on every rebuild and must hold no state of its own.
  Widget build(BuildContext context, GuidancePresentation presentation);
}
