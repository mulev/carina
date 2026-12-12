import 'help_content.dart';

/// A run of FAQ entries under one optional header.
class HelpFaqGroup {
  /// Creates a group of [entries] headed by [title], or untitled when the
  /// entries carry no category.
  const HelpFaqGroup({required this.entries, this.title});

  /// Entries of this group, in the order the app listed them.
  final List<HelpFaqEntry> entries;

  /// The category these entries share. Null for the uncategorised group.
  final String? title;
}

/// Groups [entries] by category in first-appearance order, keeping entry order
/// inside each group, and drops anything [query] does not match.
///
/// A query matches an entry when it appears in the question or in the answer —
/// the donor behaviour, where searching "top-right corner" finds the entry
/// whose answer says it. A group the query empties is dropped with its header.
/// Matching ignores case and nothing else: the query is matched as typed, so
/// a trailing space narrows rather than being quietly dropped, and a query of
/// spaces alone matches the entries that contain one.
List<HelpFaqGroup> groupFaqEntries(
  List<HelpFaqEntry> entries, {
  String query = '',
}) {
  final needle = query.toLowerCase();
  // Dart maps iterate in insertion order, which is what makes
  // first-appearance grouping need no sort.
  final byCategory = <String?, List<HelpFaqEntry>>{};

  for (final entry in entries) {
    if (needle.isNotEmpty &&
        !entry.question.toLowerCase().contains(needle) &&
        !entry.answer.toLowerCase().contains(needle)) {
      continue;
    }
    byCategory.putIfAbsent(entry.category, () => []).add(entry);
  }

  return [
    for (final MapEntry(key: category, value: grouped) in byCategory.entries)
      HelpFaqGroup(title: category, entries: grouped),
  ];
}
