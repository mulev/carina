/// Teaching a user how an app works: one engine that decides when, and the
/// renderers that decide how.
///
/// Carina owns the affordance — when a lesson fires, that it fires once, and
/// what it costs the budget. The app owns the content: every sentence is
/// resolved through `GuidanceLesson.copy` from the app's own localizations,
/// and no surface, feature or inhibitor is named here.
///
/// Nothing in `carina.dart` exports this facet. An app that never imports
/// `package:carina/guidance.dart` pays nothing for it.
///
/// See `docs/02-architecture/guidance.md`.
library;

export 'src/guidance/guidance_context.dart';
export 'src/guidance/guidance_engine.dart';
export 'src/guidance/guidance_host.dart';
export 'src/guidance/guidance_ledger.dart';
export 'src/guidance/guidance_lesson.dart';
export 'src/guidance/guidance_presenter.dart';
export 'src/guidance/guidance_progress.dart';
export 'src/guidance/guidance_progress_tracker.dart';
export 'src/guidance/guidance_surface.dart';
export 'src/guidance/note/guidance_note.dart';
export 'src/guidance/note/inline_note_presenter.dart';
export 'src/guidance/spotlight/guidance_spotlight.dart';
export 'src/guidance/spotlight/spotlight_presenter.dart';
export 'src/guidance/spotlight/spotlight_step.dart';
