/// Runtime-tunable thresholds for duplicate detection.
///
/// Mutable statics because a debug panel writes them live while the app runs,
/// and every read site has to see the change on the next comparison. An
/// injected value would be a different feature, not the same one with better
/// hygiene.
class StringSimilarityConfig {
  /// At or above this score, two items are the same thing.
  static double highConfidenceThreshold = 0.85;

  /// Below this score, two items are unrelated; between the two, ask.
  static double lowConfidenceThreshold = 0.65;
}

/// Scores how closely two title/subtitle pairs describe the same thing.
class StringSimilarity {
  /// Combines title and subtitle similarity into a single confidence score.
  static double combined(
    String titleA,
    String titleB,
    String? subtitleA,
    String? subtitleB,
  ) =>
      0.6 * titleScore(titleA, titleB) +
      0.4 * subtitleScore(subtitleA, subtitleB);

  /// Strips everything after the first `;` or `:` and lowercases.
  ///
  /// "Frankenstein; or, the modern prometheus" → "frankenstein"
  static String normalizeTitle(String title) {
    final idx = title.indexOf(RegExp(r'[;:]'));
    final primary = idx > 0 ? title.substring(0, idx) : title;
    return primary.trim().toLowerCase();
  }

  /// Scores two titles by edit distance, after [normalizeTitle].
  static double titleScore(String a, String b) {
    final la = normalizeTitle(a);
    final lb = normalizeTitle(b);
    if (la == lb) return 1.0;
    final d = _levenshtein(la, lb);
    final maxLen = la.length > lb.length ? la.length : lb.length;
    return maxLen == 0 ? 1.0 : 1.0 - d / maxLen;
  }

  /// Scores two subtitles, treating two absent ones as a match.
  static double subtitleScore(String? a, String? b) {
    if (a == null && b == null) return 1.0;
    if (a == null || b == null) return 0.0;
    return _jaroWinkler(a.toLowerCase(), b.toLowerCase());
  }

  /// Computes edit distance with the classic dynamic-programming matrix.
  ///
  /// The nested loops are intentional here: each cell depends on its left,
  /// top, and top-left neighbors, so the algorithm is inherently O(n*m).
  static int _levenshtein(String a, String b) {
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    final m = a.length;
    final n = b.length;
    final dp = List<List<int>>.generate(
      m + 1,
      (i) => List<int>.filled(n + 1, 0),
    );
    for (var i = 0; i <= m; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= n; j++) {
      dp[0][j] = j;
    }
    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        if (a[i - 1] == b[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1];
        } else {
          dp[i][j] =
              1 +
              [
                dp[i - 1][j],
                dp[i][j - 1],
                dp[i - 1][j - 1],
              ].reduce((x, y) => x < y ? x : y);
        }
      }
    }
    return dp[m][n];
  }

  /// Computes the Jaro similarity windowed character match score.
  static double _jaro(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final matchDist =
        ([a.length, b.length].reduce((x, y) => x > y ? x : y) ~/ 2) - 1;
    final matchDistSafe = matchDist < 0 ? 0 : matchDist;
    final aMatches = List<bool>.filled(a.length, false);
    final bMatches = List<bool>.filled(b.length, false);
    var matches = 0;
    var transpositions = 0;

    for (var i = 0; i < a.length; i++) {
      final start = (i - matchDistSafe) < 0 ? 0 : (i - matchDistSafe);
      final end = (i + matchDistSafe + 1) > b.length
          ? b.length
          : (i + matchDistSafe + 1);
      for (var j = start; j < end; j++) {
        if (bMatches[j] || a[i] != b[j]) continue;
        aMatches[i] = true;
        bMatches[j] = true;
        matches++;
        break;
      }
    }

    if (matches == 0) return 0.0;

    var k = 0;
    for (var i = 0; i < a.length; i++) {
      if (!aMatches[i]) continue;
      while (!bMatches[k]) {
        k++;
      }
      if (a[i] != b[k]) transpositions++;
      k++;
    }

    return (matches / a.length +
            matches / b.length +
            (matches - transpositions / 2.0) / matches) /
        3.0;
  }

  /// Adds a prefix bonus to [_jaro] for strings that start the same way.
  static double _jaroWinkler(String a, String b) {
    final jaro = _jaro(a, b);
    var prefixLen = 0;
    for (
      var i = 0;
      i < [a.length, b.length, 4].reduce((x, y) => x < y ? x : y);
      i++
    ) {
      if (a[i] == b[i]) {
        prefixLen++;
      } else {
        break;
      }
    }
    return jaro + prefixLen * 0.1 * (1.0 - jaro);
  }
}
