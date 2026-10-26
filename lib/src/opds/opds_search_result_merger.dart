import '../catalog/catalog_entry.dart';
import '../utils/string_similarity.dart';

/// Collapses same-work search results into one entry per work.
///
/// Two entries belong to the same work when their title-plus-author similarity
/// meets [StringSimilarityConfig.highConfidenceThreshold] **and** they share a
/// language. The first entry of a cluster (in feed order) becomes the
/// representative; the rest are folded into its [CatalogEntry.mergedMembers].
/// Singletons pass through unchanged. The merge is pure — no I/O, no shared
/// state.
class OpdsSearchResultMerger {
  /// Holds no state; one instance serves every merge.
  const OpdsSearchResultMerger();

  /// Returns [entries] with same-work clusters folded into their first member.
  List<CatalogEntry> merge(List<CatalogEntry> entries) {
    final reps = <CatalogEntry>[];
    final members = <List<CatalogEntry>>[];

    for (final entry in entries) {
      final i = reps.indexWhere((rep) => _sameWork(rep, entry));
      if (i == -1) {
        reps.add(entry);
        members.add([]);
      } else {
        members[i].add(entry);
      }
    }

    return [
      for (var i = 0; i < reps.length; i++)
        members[i].isEmpty ? reps[i] : _withMembers(reps[i], members[i]),
    ];
  }

  /// Two languages match only when equal. `null` is "unknown": it merges with
  /// another `null` but never with a coded language.
  bool _sameWork(CatalogEntry a, CatalogEntry b) =>
      a.language == b.language &&
      StringSimilarity.combined(a.title, b.title, a.author, b.author) >=
          StringSimilarityConfig.highConfidenceThreshold;

  CatalogEntry _withMembers(CatalogEntry rep, List<CatalogEntry> members) =>
      CatalogEntry(
        id: rep.id,
        title: rep.title,
        author: rep.author,
        summary: rep.summary,
        // Both halves travel, whichever of them the catalog filled: an item
        // with no summary carries only details, one with nothing else carries
        // only the lead, and dropping either reads as an item the catalog said
        // less about.
        descriptionMarkup: rep.descriptionMarkup,
        descriptionDetailsMarkup: rep.descriptionDetailsMarkup,
        updated: rep.updated,
        links: rep.links,
        subjects: rep.subjects,
        language: rep.language,
        mergedMembers: members,
      );
}
