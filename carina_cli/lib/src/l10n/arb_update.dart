import 'dart:io';

import 'package:path/path.dart' as p;

import 'arb_layout.dart';

/// What upserting one locale's keys produced.
typedef UpsertCounts = ({int added, int updated, int unchanged});

/// One ARB file's share of an upsert run.
typedef UpsertOutcome = ({String name, bool missing, UpsertCounts counts});

/// One ARB file's share of a delete run.
typedef DeleteOutcome = ({String name, int removed});

/// Applies [updates] to [data] in place, reporting what moved.
///
/// Mirrors `upsert_arb` in the Python this replaces: a key already holding the
/// requested value is left alone, a key holding something else is overwritten
/// in place so key order survives, a key that is absent is appended at the end.
UpsertCounts upsertArb(Map<String, dynamic> data, Map<String, String> updates) {
  var added = 0;
  var updated = 0;
  for (final entry in updates.entries) {
    if (!data.containsKey(entry.key)) {
      data[entry.key] = entry.value;
      added++;
    } else if (data[entry.key] != entry.value) {
      data[entry.key] = entry.value;
      updated++;
    }
  }
  return (
    added: added,
    updated: updated,
    unchanged: updates.length - added - updated,
  );
}

/// Removes every key in [keys] from [data], counting each one once.
///
/// `keys.toSet()` is Dart's insertion-ordered set, which is what komiro's
/// `dict.fromkeys(keys)` is there for: a key listed twice is removed once and
/// counted once.
int deleteArbKeys(Map<String, dynamic> data, List<String> keys) {
  var removed = 0;
  for (final key in keys.toSet()) {
    if (!data.containsKey(key)) continue;
    data.remove(key);
    removed++;
  }
  return removed;
}

/// Runs one update over an app's ARB files.
class ArbUpdate {
  /// Operates on the files [layout] resolves.
  ArbUpdate(this.layout);

  /// Where the ARB files are, and what they are called.
  final ArbLayout layout;

  /// Upserts every locale in [payload], in sorted locale order.
  ///
  /// A locale whose ARB is not on disk yields a `missing` outcome and is
  /// skipped, never created: a new locale file is a project decision, not
  /// something a translation payload gets to make.
  List<UpsertOutcome> upsert(
    Map<String, Map<String, String>> payload, {
    bool dryRun = false,
  }) {
    final outcomes = <UpsertOutcome>[];
    for (final locale in payload.keys.toList()..sort()) {
      final path = layout.arbFor(locale);
      final file = File(path);
      if (!file.existsSync()) {
        outcomes.add((
          name: p.basename(path),
          missing: true,
          counts: (added: 0, updated: 0, unchanged: 0),
        ));
        continue;
      }
      final doc = ArbDocument.read(path);
      final counts = upsertArb(doc.entries, payload[locale]!);
      if (!dryRun && (counts.added > 0 || counts.updated > 0)) {
        file.writeAsStringSync(doc.render());
      }
      outcomes.add((name: p.basename(path), missing: false, counts: counts));
    }
    return outcomes;
  }

  /// Removes [keys] from every ARB file, template locale included.
  List<DeleteOutcome> delete(List<String> keys, {bool dryRun = false}) {
    final outcomes = <DeleteOutcome>[];
    for (final path in layout.arbFiles()) {
      final doc = ArbDocument.read(path);
      final removed = deleteArbKeys(doc.entries, keys);
      if (!dryRun && removed > 0) {
        File(path).writeAsStringSync(doc.render());
      }
      outcomes.add((name: p.basename(path), removed: removed));
    }
    return outcomes;
  }
}
