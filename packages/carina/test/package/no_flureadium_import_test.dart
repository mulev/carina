import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Packages carina must never depend on, each with the reason its failure
/// message should carry.
const forbiddenPackages = <({String name, String reason})>[
  (
    name: 'flureadium',
    reason:
        'flureadium is LGPL-3.0, and Dart links statically, so an LGPL node '
        'anywhere in carina\'s graph propagates copyleft to every consuming '
        'app. Declare a contract in carina and let the app supply the '
        'flureadium-backed implementation',
  ),
];

/// Every facet barrel plus the root library. Listed rather than counted so that
/// deleting a barrel fails here instead of silently shrinking the scan.
const expectedLibraries = <String>{
  'carina.dart',
  'design_system.dart',
  'layout.dart',
  'utils.dart',
  'images.dart',
  'observability.dart',
  'services.dart',
  'l10n.dart',
  'debug.dart',
  'items.dart',
  'collection.dart',
  'acquisition.dart',
  'catalog.dart',
  'opds.dart',
  'viewer.dart',
  'monetization.dart',
  'guidance.dart',
  'help.dart',
};

void main() {
  final dartFiles =
      Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  group('carina/lib declares no copyleft dependency', () {
    // Without this, a wrong directory or a deleted barrel would make every
    // rule below pass vacuously.
    test('every facet barrel is present', () {
      final roots = Directory('lib')
          .listSync()
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .toSet();
      expect(roots, containsAll(expectedLibraries));
    });

    for (final file in dartFiles) {
      for (final forbidden in forbiddenPackages) {
        test('${file.path} does not import package:${forbidden.name}', () {
          expect(
            file.readAsStringSync().contains('package:${forbidden.name}'),
            isFalse,
            reason:
                '${file.path} imports package:${forbidden.name} — '
                '${forbidden.reason}.',
          );
        });
      }
    }

    for (final forbidden in forbiddenPackages) {
      test('pubspec.yaml declares no ${forbidden.name} dependency', () {
        expect(
          File('pubspec.yaml').readAsLinesSync().any(
            (line) => line.trimLeft().startsWith('${forbidden.name}:'),
          ),
          isFalse,
          reason:
              'pubspec.yaml declares ${forbidden.name} — ${forbidden.reason}.',
        );
      });
    }
  });
}
