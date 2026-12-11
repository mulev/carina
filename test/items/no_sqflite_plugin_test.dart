// `sqflite` is a Flutter plugin: declaring it would link SQLite's Android,
// iOS and macOS code into every app that depends on carina, opened store or
// not, and plugin registration is not tree-shaken away. So the store compiles
// against `sqflite_common` — pure Dart — and the app passes the factory in.
// Convention cannot hold that line; this suite can.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/mock_convention.dart';

/// The plugin half of the sqflite family, each with the reason its failure
/// message should carry.
const bannedDependencies = <({String name, String reason})>[
  (
    name: 'sqflite',
    reason:
        'it is the Flutter plugin, so every consumer would ship SQLite '
        'native code whether or not it ever opens a store. Depend on '
        'sqflite_common and take the DatabaseFactory from the app',
  ),
  (name: 'sqflite_android', reason: 'it is the Android plugin behind sqflite'),
  (name: 'sqflite_darwin', reason: 'it is the iOS and macOS plugin'),
  (
    name: 'sqflite_platform_interface',
    reason: 'it exists only to serve those plugins',
  ),
];

/// The names declared under [section] of `pubspec.yaml`.
Set<String> declaredIn(String section) {
  final lines = File('pubspec.yaml').readAsLinesSync();
  final start = lines.indexOf('$section:');
  expect(start, isNonNegative, reason: 'pubspec.yaml has no $section: block');

  final names = <String>{};
  for (final line in lines.skip(start + 1)) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith(' ')) break;
    if (line.startsWith('    ')) continue;
    names.add(line.trim().split(':').first);
  }
  return names;
}

// The directory read is `mock_convention.dart`'s: same list-recursive,
// filter-to-dart, sort-by-path walk, and it takes the root it reads.

void main() {
  group('sqflite stays opt-in', () {
    // Without this, every rule below would pass on a package that simply has
    // no store in it.
    test('the pure-Dart half is the declared dependency', () {
      expect(declaredIn('dependencies'), contains('sqflite_common'));
      expect(declaredIn('dev_dependencies'), contains('sqflite_common_ffi'));
    });

    for (final banned in bannedDependencies) {
      test('pubspec.yaml declares no ${banned.name} dependency', () {
        expect(
          declaredIn('dependencies'),
          isNot(contains(banned.name)),
          reason: 'pubspec.yaml declares ${banned.name} — ${banned.reason}.',
        );
      });
    }

    // Held as a pattern rather than a literal: this file lives in the tree it
    // scans, and a literal here would make the suite report itself. The
    // lookahead is what keeps `sqflite_common` out of the match.
    final pluginImport = RegExp(r'package:sqflite(?!_)/');

    for (final file in [...readTestTree('lib'), ...readTestTree('test')]) {
      test('${file.path} does not import the plugin', () {
        expect(
          pluginImport.hasMatch(file.content),
          isFalse,
          reason:
              '${file.path} imports the plugin — ${bannedDependencies.first.reason}.',
        );
      });
    }
  });

  group('the store resolves no path of its own', () {
    // The donor hard-codes `books.db` under the platform database directory
    // (`database_helper.dart:18-24`). Where an app's database lives is the
    // app's decision, so the store takes a complete path and never reaches for
    // a path plugin to build one.
    for (final file in readTestTree('lib/src/items')) {
      test('${file.path} names no platform path API', () {
        expect(
          file.content.contains('path_provider'),
          isFalse,
          reason: file.path,
        );
        expect(
          file.content.contains('getDatabasesPath'),
          isFalse,
          reason: file.path,
        );
      });
    }
  });
}
