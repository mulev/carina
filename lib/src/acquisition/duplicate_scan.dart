import '../items/carina_item.dart';
import '../items/item_import_result.dart';
import '../utils/carina_logger.dart';
import '../utils/string_similarity.dart';
import 'item_fingerprint.dart';

/// A stored item an incoming acquisition already matches, with how sure the
/// scan is about it.
typedef DuplicateMatch<T extends CarinaItem> = ({
  T item,
  DuplicateConfidence confidence,
});

/// Answers whether the collection already holds what is being acquired.
///
/// Three passes in order: content hash, external identifier, then title
/// similarity. The first hit wins and the later passes never run — a hash
/// match is definitive and a scored guess must never override it.
///
/// The donor ran three indexed SQL queries against its own table. Carina has
/// no table, so the scan takes one [loadExisting] callback and does all three
/// passes in memory over the one list.
///
/// ponytail: linear in collection size per import, which is free at a few
/// thousand items. An app past that supplies a [loadExisting] that pre-filters,
/// or this grows an indexed lookup seam.
final class DuplicateScan<T extends CarinaItem> {
  /// Reads candidates through [loadExisting] and their evidence through
  /// [fingerprintOf].
  ///
  /// [compareTitles] off leaves hash and identifier as the only passes, for a
  /// collection where two items may legitimately share a title.
  const DuplicateScan({
    required Future<List<T>> Function() loadExisting,
    required ItemFingerprint Function(T item) fingerprintOf,
    this.compareTitles = true,
  }) : _loadExisting = loadExisting,
       _fingerprintOf = fingerprintOf;

  final Future<List<T>> Function() _loadExisting;
  final ItemFingerprint Function(T item) _fingerprintOf;

  /// Whether the similarity pass runs when hash and identifier both miss.
  final bool compareTitles;

  /// The stored item [incoming] already matches, or null.
  ///
  /// [title] and [subtitle] feed the similarity pass only; with no title there
  /// is nothing to score and the pass is skipped.
  Future<DuplicateMatch<T>?> find({
    required ItemFingerprint incoming,
    String? title,
    String? subtitle,
  }) async {
    final existing = await _loadExisting();

    final hash = incoming.contentHash;
    if (hash != null) {
      final match = _firstWhere(
        existing,
        (fingerprint) => fingerprint.contentHash == hash,
      );
      if (match != null) {
        return (item: match, confidence: DuplicateConfidence.definitive);
      }
    }

    final externalId = incoming.externalId;
    if (externalId != null) {
      final match = _firstWhere(
        existing,
        (fingerprint) => fingerprint.externalId == externalId,
      );
      if (match != null) {
        return (item: match, confidence: DuplicateConfidence.definitive);
      }
    }

    if (!compareTitles || title == null) return null;

    final best = _bestMatch(title, subtitle, existing);
    if (best == null) return null;
    final confidence =
        best.score >= StringSimilarityConfig.highConfidenceThreshold
        ? DuplicateConfidence.high
        : DuplicateConfidence.low;
    CarinaLogger.debug(
      'similarity matched "${best.item.title}" '
      'score=${best.score} confidence=$confidence',
      channel: 'Import',
    );
    return (item: best.item, confidence: confidence);
  }

  T? _firstWhere(List<T> existing, bool Function(ItemFingerprint) matches) {
    for (final item in existing) {
      if (matches(_fingerprintOf(item))) return item;
    }
    return null;
  }

  /// The highest-scoring candidate above the low-confidence threshold, with
  /// the score that admitted it. Ties keep the first candidate.
  ({T item, double score})? _bestMatch(
    String title,
    String? subtitle,
    List<T> existing,
  ) {
    final ours = StringSimilarity.normalizeTitle(title);
    // Skipping the edit-distance matrix for titles too far apart in length to
    // clear the threshold is what keeps a large collection cheap. The bound is
    // exact — nothing dropped here could have matched. `combined` is
    // `0.6 * title + 0.4 * subtitle` with `subtitle <= 1.0`, so clearing `t`
    // needs `title >= (t - 0.4) / 0.6`, and an edit distance is never below
    // the length gap. Derived rather than a literal because the threshold is a
    // mutable static the debug tools move at runtime.
    final widestGap = _widestLengthGap;
    T? best;
    var bestScore = 0.0;
    for (final item in existing) {
      final theirs = StringSimilarity.normalizeTitle(item.title);
      final longest = ours.length > theirs.length ? ours.length : theirs.length;
      if ((ours.length - theirs.length).abs() > longest * widestGap) continue;

      final score = StringSimilarity.combined(
        title,
        item.title,
        subtitle,
        item.subtitle,
      );
      if (score < StringSimilarityConfig.lowConfidenceThreshold) continue;
      if (best == null || score > bestScore) {
        best = item;
        bestScore = score;
      }
    }
    return best == null ? null : (item: best, score: bestScore);
  }

  static double get _widestLengthGap {
    final neededTitleScore =
        (StringSimilarityConfig.lowConfidenceThreshold - 0.4) / 0.6;
    if (neededTitleScore <= 0) return 1.0;
    if (neededTitleScore >= 1) return 0.0;
    return 1.0 - neededTitleScore;
  }
}
