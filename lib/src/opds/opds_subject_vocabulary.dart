/// Which `<category>` schemes classify rather than describe.
///
/// A catalog classifies with more than one vocabulary at a time: Project
/// Gutenberg's page for *Pride and Prejudice* sends seven terms under
/// `http://purl.org/dc/terms/LCSH` (subjects), one under `.../LCC` (a shelf
/// code) and one under `.../DCMIType` (a media type). Only the LCSH seven are
/// what the item is about.
abstract final class OpdsSubjectVocabulary {
  /// Matched on the scheme's last path segment, so the bare spelling (`LCC`)
  /// and the full URI (`http://purl.org/dc/terms/LCC`) resolve the same way.
  static const Set<String> _apparatus = {'lcc', 'dcmitype'};

  /// The vocabulary [scheme] belongs to: its last path segment, lower-cased.
  /// Null when the category names no scheme at all.
  static String? vocabularyOf(String? scheme) {
    if (scheme == null || scheme.isEmpty) return null;
    final parts = scheme.split('/').where((p) => p.isNotEmpty);
    return (parts.isEmpty ? scheme : parts.last).toLowerCase();
  }

  /// Whether a category filed under [scheme] names a subject.
  ///
  /// No scheme is a subject: a catalog publishing plain tags says nothing
  /// about vocabularies. An unknown scheme is a subject too — only the two
  /// apparatus vocabularies are excluded, and the rule is the scheme, never
  /// the term, so no string blacklist is involved.
  static bool isSubject(String? scheme) {
    final name = vocabularyOf(scheme);
    return name == null || !_apparatus.contains(name);
  }
}
