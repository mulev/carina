import 'dart:convert';
import 'dart:io';

import '../doctor/target_app.dart';
import 'arb_layout.dart';

/// Which locales still need a review, which already have one, and which have
/// no ARB at all.
class ReviewStatus {
  const ReviewStatus._(this.pending, this.done, this.missingArb);

  /// Sorts [layout]'s locales into the three buckets.
  ///
  /// [only] replaces discovery and keeps the caller's order, empty elements
  /// included. [force] moves a reviewed locale back to pending.
  factory ReviewStatus.scan(
    TargetApp app,
    ArbLayout layout, {
    List<String>? only,
    bool force = false,
  }) {
    final pending = <String>[];
    final done = <String>[];
    final missingArb = <String>[];
    for (final locale in only ?? layout.locales()) {
      if (!File(layout.arbFor(locale)).existsSync()) {
        missingArb.add(locale);
        continue;
      }
      final reviewed = File(app.l10nReviewFor(locale)).existsSync();
      (reviewed && !force ? done : pending).add(locale);
    }
    return ReviewStatus._(pending, done, missingArb);
  }

  /// The locales whose review is still to be written.
  final List<String> pending;

  /// The locales that already have one.
  final List<String> done;

  /// The locales named by [ReviewStatus.scan]'s `only` that have no ARB.
  ///
  /// Returned rather than printed: the report on stdout has to stay parseable,
  /// so the command writes these to stderr.
  final List<String> missingArb;

  /// The report, as the two-space JSON the Python printed.
  String render() => const JsonEncoder.withIndent('  ').convert({
    'pending': pending,
    'done': done,
    'pendingCount': pending.length,
    'doneCount': done.length,
  });
}
