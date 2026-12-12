import 'package:flutter/foundation.dart' show immutable;

/// How far through an item the user is.
///
/// [fraction] is carina's to understand; [resumeToken] is the app's, and
/// carina never parses it. A reading app stores a serialised Readium locator,
/// a tutoring app a lesson reference, a garden app a photo index — carina
/// stores the string and hands it back.
@immutable
class ItemProgress {
  /// Normalises [fraction] and keeps [resumeToken] exactly as given.
  ItemProgress({required double fraction, this.resumeToken})
    : fraction = _normalise(fraction);

  /// Position through the item, 0.0 to 1.0 inclusive.
  final double fraction;

  /// The app's own resume handle, stored verbatim.
  final String? resumeToken;

  /// Non-finite is no progress; anything outside the range is clamped.
  ///
  /// The value reaches a SQLite REAL column, where a NaN cannot be read back,
  /// so the normalisation is a trust boundary rather than a convenience.
  static double _normalise(double value) =>
      value.isFinite ? value.clamp(0.0, 1.0) : 0.0;

  /// This position with [fraction] or [resumeToken] replaced.
  ItemProgress copyWith({double? fraction, String? resumeToken}) =>
      ItemProgress(
        fraction: fraction ?? this.fraction,
        resumeToken: resumeToken ?? this.resumeToken,
      );

  /// Two positions are the same when they resume to the same place.
  ///
  /// No timestamp takes part: [ItemProgressTracker] compares the probe's
  /// answer against the last saved one before it goes near the database, and a
  /// field that changed every tick would defeat that check.
  @override
  bool operator ==(Object other) =>
      other is ItemProgress &&
      other.fraction == fraction &&
      other.resumeToken == resumeToken;

  @override
  int get hashCode => Object.hash(fraction, resumeToken);

  @override
  String toString() => 'ItemProgress($fraction, $resumeToken)';
}
