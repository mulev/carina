import 'package:flutter/widgets.dart';

import '../guidance_presenter.dart';
import 'guidance_note.dart';

/// Presents a lesson as an inline note anchored to its target.
///
/// The quiet renderer: it explains one control without dimming the screen or
/// taking the user anywhere. A surface that teaches one thing at a time wants
/// this one.
class InlineNotePresenter implements GuidancePresenter {
  /// A presenter that draws every lesson as a [GuidanceNote].
  const InlineNotePresenter();

  @override
  Widget build(BuildContext context, GuidancePresentation presentation) =>
      GuidanceNote(
        target: presentation.target,
        message: presentation.lesson.copy(context),
        obstructions: presentation.obstructions,
        paintedKey: presentation.paintedKey,
        onDismiss: presentation.onDismiss,
      );
}
