@Tags(['build'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The carina facets `lib/main_minimal.dart` legitimately reaches.
///
/// Everything else under `package:carina/src/` is the opt-out set, derived
/// below as the complement rather than listed — a facet a later phase adds is
/// covered without anyone remembering to add it here.
const alwaysOn = {
  'bootstrap',
  'collection',
  'design_system',
  'images',
  'items',
  'l10n',
  'layout',
  'observability',
  'services',
  'utils',
};

/// One release build, measured.
typedef SizeReport = ({int libappBytes, Map<String, int> carinaFacets});

/// Every byte under [node], including its own.
int _total(Map<String, Object?> node) {
  final children = node['children'] as List<Object?>?;
  final own = (node['value'] as int?) ?? 0;
  if (children == null) return own;
  return children.fold<int>(
    0,
    (sum, child) => sum + _total(child! as Map<String, Object?>),
  );
}

/// The first child of [node] whose name satisfies [matches], or null.
Map<String, Object?>? _child(
  Map<String, Object?> node,
  bool Function(String name) matches,
) {
  for (final child in (node['children'] as List<Object?>? ?? const [])) {
    final map = child! as Map<String, Object?>;
    if (matches(map['n']! as String)) return map;
  }
  return null;
}

/// Depth-first search for the AOT snapshot node, wherever the archive put it.
Map<String, Object?>? _findLibapp(Map<String, Object?> node) {
  if ((node['n'] as String? ?? '').startsWith('libapp.so')) return node;
  for (final child in (node['children'] as List<Object?>? ?? const [])) {
    final found = _findLibapp(child! as Map<String, Object?>);
    if (found != null) return found;
  }
  return null;
}

/// Builds [target] for arm64 and reads the size breakdown back.
///
/// The flavor is not optional: `android/app/build.gradle.kts` declares the
/// `fixtures` dimension, so Gradle emits no flavorless variant. `prod` is the
/// baseline because it is the one that ships without the fixture asset.
Future<SizeReport> buildAndAnalyse({required String target}) async {
  final build = await Process.run('flutter', [
    'build',
    'apk',
    '--release',
    '--flavor',
    'prod',
    '--target-platform=android-arm64',
    '--analyze-size',
    '--target=$target',
  ]);
  expect(
    build.exitCode,
    0,
    reason: 'building $target failed:\n${build.stderr}',
  );

  final summary = RegExp(
    r'analysis can be found at: (\S+)',
  ).firstMatch(build.stdout as String);
  expect(summary, isNotNull, reason: '--analyze-size wrote no summary path');

  final root =
      jsonDecode(File(summary!.group(1)!).readAsStringSync())
          as Map<String, Object?>;
  final libapp = _findLibapp(root);
  expect(libapp, isNotNull, reason: 'no libapp.so in the size report');

  // package:carina/package:carina/src/<facet>, plus the generated
  // localizations that sit beside `src` rather than inside it.
  final outer = _child(libapp!, (name) => name == 'package:carina');
  final inner = outer == null
      ? null
      : _child(outer, (name) => name == 'package:carina');
  // The report flattens a single-child chain into one node named with the
  // whole path, so `src/help` holding one file arrives as
  // `help/help_sheet.dart`. Keying on the first segment is what keeps a facet
  // that survived into the minimal build from hiding behind a longer name.
  final facets = <String, int>{};
  void add(String path, Map<String, Object?> node) {
    final facet = path.split('/').first;
    facets[facet] = (facets[facet] ?? 0) + _total(node);
  }

  for (final child in (inner?['children'] as List<Object?>? ?? const [])) {
    final map = child! as Map<String, Object?>;
    final name = map['n']! as String;
    if (name != 'src') {
      // The generated localizations sit beside `src`, under the same name.
      add(name, map);
      continue;
    }
    for (final facet in (map['children'] as List<Object?>? ?? const [])) {
      final node = facet! as Map<String, Object?>;
      add(node['n']! as String, node);
    }
  }

  return (libappBytes: (libapp['value'] as int?) ?? 0, carinaFacets: facets);
}

void main() {
  test('opt-in costs nothing', () async {
    final allOn = await buildAndAnalyse(target: 'lib/main.dart');
    final minimal = await buildAndAnalyse(target: 'lib/main_minimal.dart');

    final optOut = allOn.carinaFacets.keys.toSet().difference(alwaysOn);
    expect(optOut, isNotEmpty, reason: 'the all-on build linked no facet');

    for (final facet in optOut) {
      expect(
        minimal.carinaFacets[facet] ?? 0,
        0,
        reason: '$facet survived into a build that never registered it',
      );
    }

    final removed = optOut.fold<int>(
      0,
      (sum, facet) => sum + allOn.carinaFacets[facet]!,
    );
    // (c) A floor that makes a vacuous pass impossible: an all-on build that
    // attributes less than this to the opt-in facets measured the wrong thing.
    expect(
      removed,
      greaterThanOrEqualTo(150 * 1024),
      reason: 'the opt-in facets are implausibly small: $removed bytes',
    );
    // (b) The removal has to be proportionate, not a rounding artefact. The
    // 10% is slack for leaf code the minimal build legitimately shares and the
    // all-on attribution charges to an opt-out subtree; (a) already forbids
    // residue, so this is not a tolerance.
    expect(
      allOn.libappBytes - minimal.libappBytes,
      greaterThanOrEqualTo((removed * 0.90).round()),
      reason:
          'libapp.so went from ${allOn.libappBytes} to '
          '${minimal.libappBytes} while $removed bytes of facets left',
    );

    // The numbers the slice's Measurements block records.
    // ignore: avoid_print
    print(
      'libapp all-on=${allOn.libappBytes} minimal=${minimal.libappBytes} '
      'opt-out=$removed\nall-on facets: ${allOn.carinaFacets}\n'
      'minimal facets: ${minimal.carinaFacets}',
    );
  }, timeout: const Timeout(Duration(minutes: 40)));
}
