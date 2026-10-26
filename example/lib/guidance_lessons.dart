import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';

/// Where this app is allowed to teach, and how much it may ever spend there.
///
/// Carina ships no surface: it counts what each one spends, and the names are
/// yours. Two surfaces are equal when their ids are, so tuning a cap between
/// releases does not strand what a user has already been shown.
abstract final class AppGuidanceSurfaces {
  /// The collection screen, which may teach one lesson, once.
  static const collection = GuidanceSurface('collection', unconditionalCap: 1);
}

/// The widget a lesson points at — the collection's first cell.
final GlobalKey guidanceAnchor = GlobalKey();

/// Every lesson this app can teach, in the order it prefers them.
///
/// `earnedBudget` is one per thing worth learning. Carina has no opinion on
/// the number; it only refuses to exceed it.
final GuidanceEngine appGuidanceEngine = GuidanceEngine(
  ledger: GuidanceLedger(),
  tracker: GuidanceProgressTracker(),
  earnedBudget: 1,
  catalog: [
    GuidanceLesson(
      id: 'lesson_collection_first_open',
      surface: AppGuidanceSurfaces.collection,
      tier: GuidanceTier.unconditional,
      copy: (context) => AppLocalizations.of(context)!.guidanceFirstOpen,
    ),
  ],
);

/// Wraps the shell with this app's guidance renderer.
///
/// The host paints only what the presenter returns, so the rest of the box
/// stays transparent to hit testing: a lesson explains the screen without
/// taking it over.
Widget appGuidanceOverlay(BuildContext context, Widget child) {
  return Stack(
    children: [
      child,
      GuidanceHost(
        engine: appGuidanceEngine,
        surface: AppGuidanceSurfaces.collection,
        anchorFor: (lesson) => guidanceAnchor,
        presenter: const InlineNotePresenter(),
      ),
    ],
  );
}
