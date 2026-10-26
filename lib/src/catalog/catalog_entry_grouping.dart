import 'package:flutter/foundation.dart';

import 'catalog_entry.dart';
import 'catalog_feed.dart';

/// What the loaded items are grouped by.
enum CatalogGroupAxis {
  /// What the rows say they are about.
  subject,

  /// Who the rows credit.
  author,

  /// What language the rows declare.
  language,
}

/// One heading and the entries under it.
@immutable
class CatalogEntryGroup {
  /// Holds one heading's rows.
  const CatalogEntryGroup({required this.key, required this.entries});

  /// The source's own word for this group — a subject, an author name or a
  /// language code. Null for the one closing group that holds everything left
  /// over; a surface renders its own localized heading for that one.
  final String? key;

  /// The rows under this heading, in the order the source listed them.
  final List<CatalogEntry> entries;
}

/// What one screen draws: the groups, the axis they were made on, and the
/// axes the rows on screen could be grouped by.
@immutable
class CatalogGroupedView {
  /// Holds one grouped screen.
  const CatalogGroupedView({
    required this.groups,
    required this.axis,
    required this.offered,
  });

  /// The groups, largest first.
  final List<CatalogEntryGroup> groups;

  /// The axis these groups were made on.
  final CatalogGroupAxis axis;

  /// Every axis worth offering for these rows.
  final List<CatalogGroupAxis> offered;
}

/// Groups a flat list of rows by what the rows themselves carry.
///
/// Every answer comes out of the entries handed in. Nothing is fetched, so the
/// type holds no state and every member is static: the app groups by what the
/// list itself published, and the list is all there is.
abstract final class CatalogEntryGrouping {
  /// Whether this response published no ways in.
  ///
  /// A way-in row leads to another level without being an item itself, which
  /// is what [holdsItem] decides. A source's own index covers everything it
  /// holds, so where one exists the app never groups.
  static bool publishesNoWaysIn(
    CatalogFeed feed, {
    CatalogEntryPredicate holdsItem = entryOffersAcquisition,
  }) => !feed.entries.any(
    (entry) => entry.isNavigationEntry && !holdsItem(entry),
  );

  /// The axes worth offering: those that produce at least one group of two or
  /// more out of what the entries themselves carry. An axis the rows say
  /// nothing about is not a chip.
  static List<CatalogGroupAxis> offeredAxes(List<CatalogEntry> entries) => [
    for (final axis in CatalogGroupAxis.values)
      if (group(entries, axis).any((g) => g.key != null)) axis,
  ];

  /// The groups this screen draws, or null where the list is the source's own
  /// shape and the app leaves it alone.
  ///
  /// Three things rule grouping out: a response that published ways in, a
  /// search — that list is the answer to what the reader asked for, not a
  /// shape to replace — and an axis set nobody can be grouped by. [chosenAxis]
  /// is what the reader last picked; it is honoured while it is still offered,
  /// so the choice survives a page append and falls back when it stops making
  /// sense.
  static CatalogGroupedView? viewFor(
    CatalogFeed? feed,
    List<CatalogEntry> entries, {
    required bool hasActiveSearch,
    required CatalogGroupAxis? chosenAxis,
    CatalogEntryPredicate holdsItem = entryOffersAcquisition,
  }) {
    if (feed == null ||
        hasActiveSearch ||
        !publishesNoWaysIn(feed, holdsItem: holdsItem)) {
      return null;
    }
    final offered = offeredAxes(entries);
    if (offered.isEmpty) return null;
    final axis = offered.contains(chosenAxis) ? chosenAxis! : offered.first;
    return CatalogGroupedView(
      groups: group(entries, axis),
      axis: axis,
      offered: offered,
    );
  }

  /// Counts how many rows carry each key, gives each row to the most widely
  /// shared key it has, shows groups of two or more largest first, and puts
  /// everything left over under one closing heading.
  static List<CatalogEntryGroup> group(
    List<CatalogEntry> entries,
    CatalogGroupAxis axis,
  ) {
    final counts = <String, int>{};
    // Identity-keyed: two rows may share an id across merged editions.
    final keysOf = Map<CatalogEntry, Set<String>>.identity();
    for (final entry in entries) {
      final keys = _keysFor(entry, axis);
      keysOf[entry] = keys;
      for (final key in keys) {
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }

    final assigned = Map<CatalogEntry, String?>.identity();
    for (final entry in entries) {
      String? best;
      for (final key in keysOf[entry]!) {
        final better =
            best == null ||
            counts[key]! > counts[best]! ||
            (counts[key] == counts[best]! && key.compareTo(best) < 0);
        if (better) best = key;
      }
      assigned[entry] = best;
    }

    final sizes = <String, int>{};
    for (final key in assigned.values) {
      if (key != null) sizes[key] = (sizes[key] ?? 0) + 1;
    }
    // Headings are ordered by size, ties alphabetically. The rows inside a
    // group keep the source's order: carina never sorts a source's list.
    final headed =
        [
          for (final key in sizes.keys)
            if (sizes[key]! >= 2) key,
        ]..sort((a, b) {
          final bySize = sizes[b]!.compareTo(sizes[a]!);
          return bySize != 0 ? bySize : a.compareTo(b);
        });

    final groups = [
      for (final key in headed)
        CatalogEntryGroup(
          key: key,
          entries: [
            for (final entry in entries)
              if (assigned[entry] == key) entry,
          ],
        ),
    ];
    final rest = [
      for (final entry in entries)
        if (!headed.contains(assigned[entry])) entry,
    ];
    if (rest.isNotEmpty) {
      groups.add(CatalogEntryGroup(key: null, entries: rest));
    }
    return groups;
  }

  static Set<String> _keysFor(CatalogEntry entry, CatalogGroupAxis axis) {
    final raw = switch (axis) {
      // Read through the labels, which keep shelving apparatus out of the
      // headings.
      CatalogGroupAxis.subject => <String?>{...entry.subjectLabels},
      CatalogGroupAxis.author => <String?>{entry.author},
      CatalogGroupAxis.language => <String?>{entry.language},
    };
    return {
      for (final key in raw)
        if (key != null && key.trim().isNotEmpty) key.trim(),
    };
  }
}
