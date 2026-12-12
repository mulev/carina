import 'package:flutter/foundation.dart';

/// Where a renderer currently is inside the item it is showing.
@immutable
class ViewerPosition {
  /// Reports a position [progress] of the way through the item.
  const ViewerPosition({
    required this.progress,
    this.unitIndex,
    this.unitCount,
    this.sectionLabel,
  });

  /// Fraction of the whole item that lies behind this position, 0..1.
  final double progress;

  /// Zero-based index of the unit on screen — page, spread, photo, slide — or
  /// null when the renderer does not paginate.
  final int? unitIndex;

  /// How many units the item has, or null when the renderer does not
  /// paginate.
  final int? unitCount;

  /// Display name of the section this position falls in — chapter, episode,
  /// album.
  ///
  /// Rendered verbatim by the chrome; carina never parses it and never
  /// resolves it itself. Null when the renderer has no sections, or has them
  /// but cannot name this one.
  final String? sectionLabel;
}

/// The contract a content renderer fulfils so carina's chrome can drive it.
///
/// Carina supplies the chrome and nothing else: it never opens a file, never
/// decodes a format and never links against a rendering engine. The chrome
/// calls only what is declared here, so a renderer that answers these members
/// gets the bars, the auto-hide, the settings sheet, the contents sheet and
/// the page dock for free.
abstract interface class ViewerNavigator {
  /// Where the renderer is now, or null before it has reported a position.
  ViewerPosition? get position;

  /// Every position the renderer moves to, including the first one after
  /// [restore].
  ///
  /// Must be a broadcast stream: the chrome and the app both listen.
  Stream<ViewerPosition> get positions;

  /// Whether a step backward is still possible, so the chrome can disable its
  /// own button instead of guessing from [position].
  bool get isAtStart;

  /// Whether a step forward is still possible.
  bool get isAtEnd;

  /// Whether this renderer groups units into sections.
  ///
  /// A photo viewer answers false, and the chrome then renders no section
  /// buttons and never calls [goToPreviousSection] or [goToNextSection].
  bool get hasSections;

  /// Moves one unit forward.
  Future<void> goToNext();

  /// Moves one unit back.
  Future<void> goToPrevious();

  /// Moves to the start of the section before this one.
  Future<void> goToPreviousSection();

  /// Moves to the start of the section after this one.
  Future<void> goToNextSection();

  /// Jumps to a unit by index.
  ///
  /// Carina clamps to `0..unitCount - 1` before it calls, so an
  /// implementation may treat an out-of-range index as an error.
  Future<void> goToUnit(int unitIndex);

  /// This renderer's own resume token for the current position, opaque to
  /// carina.
  ///
  /// `ItemProgressStore` persists it verbatim and hands it back to [restore];
  /// nothing in this facet reads inside it.
  String? get resumeToken;

  /// Reopens at [token], a value this renderer previously produced.
  Future<void> restore(String token);
}
