import 'package:flutter/widgets.dart';

import 'guidance_context.dart';
import 'guidance_progress.dart';
import 'guidance_surface.dart';

/// One lesson: what it is, where it belongs, when it may fire, and what it
/// says.
class GuidanceLesson {
  /// A lesson called [id], belonging to [surface] at [tier], whose sentence
  /// is [copy].
  const GuidanceLesson({
    required this.id,
    required this.surface,
    required this.tier,
    required this.copy,
    this.trigger = _always,
    this.teaches,
  });

  /// Stable id, also the ledger key.
  ///
  /// Never renamed — a rename re-teaches every user who already learned the
  /// lesson.
  final String id;

  /// Where this lesson belongs, and the budget it spends from.
  final GuidanceSurface surface;

  /// Whether this lesson fires on a first open or has to be earned.
  final GuidanceTier tier;

  /// The sentence, resolved at render time from the app's own localizations
  /// so a language change mid-session cannot leave a lesson speaking the
  /// previous locale.
  ///
  /// Carina never supplies this string: a lesson's content is the app's, and
  /// may carry a title the user typed.
  final String Function(BuildContext context) copy;

  /// Whether the user's current situation asks for this lesson.
  ///
  /// Takes the live screen state and the persisted counters separately,
  /// because they come from different places: the call site knows the first,
  /// the engine reads the second. Defaults to "always".
  final bool Function(GuidanceContext context, GuidanceProgress progress)
  trigger;

  /// The feature this lesson exists to teach.
  ///
  /// Using it disqualifies the lesson for good. One field rather than a
  /// clause per trigger, because a rule written out four times is a rule
  /// three of them can be missing. Nullable: a lesson may explain something
  /// that is not a control.
  final GuidanceFeature? teaches;

  static bool _always(GuidanceContext context, GuidanceProgress progress) =>
      true;
}
