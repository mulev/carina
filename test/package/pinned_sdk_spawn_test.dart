import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The two suite roots where an SDK tool must never be named bare.
///
/// `example/` is deliberately out: `example/test/sync_idempotence_test.dart`
/// and `example/test/opt_in_cost_test.dart` spawn from inside the checkout,
/// where the shim resolves the pin correctly, and churning them would buy
/// nothing. Inside these two roots the ban is free — `toolPath` is one import
/// away in `carina_cli`, and four lines in `test/`.
const scannedRoots = <String>['test', 'carina_cli/test'];

/// The call sites the rule was written for, which must be in the scan.
///
/// Without this the whole suite passes vacuously the day someone renames a
/// directory — the same vacuity guard
/// `no_flureadium_import_test.dart:53-60` carries for its barrels.
const knownCallSites = <String>[
  'test/package/publishable_test.dart',
  'carina_cli/test/integration/carina_test_native_test.dart',
];

/// A bare SDK tool handed to `Process.run`, `runSync` or `start`.
///
/// Matches the quoted tool name, so `Process.run(_dart, …)` is fine and the
/// same call with `'dart'` written out in place of `_dart` is not. The
/// example is split like that on purpose: this file is inside the scan, and
/// an inline counter-example would make the guard fail on itself. The regex
/// held as a Dart string is not the call it describes, so it does not match.
final bareSdkSpawn = RegExp(
  r"""Process\.(run|runSync|start)\(\s*'(dart|flutter)'""",
);

void main() {
  final dartFiles = <File>[
    for (final root in scannedRoots)
      ...Directory(root)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')),
  ]..sort((a, b) => a.path.compareTo(b.path));

  group('no suite names an SDK tool bare', () {
    // Without this, a renamed directory would make every rule below pass
    // vacuously.
    test('the scan covers both roots and every known call site', () {
      for (final root in scannedRoots) {
        expect(
          Directory(root).existsSync(),
          isTrue,
          reason:
              '$root is not a directory — scannedRoots is stale and the rule '
              'below covers less than it claims.',
        );
      }
      expect(dartFiles, isNotEmpty);
      expect(dartFiles.map((file) => file.path), containsAll(knownCallSites));
    });

    for (final file in dartFiles) {
      test('${file.path} resolves dart and flutter by path', () {
        expect(
          bareSdkSpawn.firstMatch(file.readAsStringSync()),
          isNull,
          reason:
              '${file.path} hands Process.run a bare SDK tool name. '
              '~/.fvm-shim resolves a bare name by walking up from the '
              "child's working directory, so a case running in a temp tree "
              "gets the machine's global SDK instead of the pin and fails on "
              "this package's sdk constraint. Resolve it by absolute path: "
              "toolPath('dart', carinaRoot) in carina_cli, the file's own "
              '_dart final in the root package.',
        );
      });
    }
  });
}
