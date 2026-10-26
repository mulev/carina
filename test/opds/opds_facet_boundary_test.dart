// New in carina: the opt-in boundary itself, asserted at source level.
//
// An app opts into OPDS by importing `package:carina/opds.dart`. An app that
// never does must not reference the parser, the dialects, the language table
// or the merger — which is only true while nothing reachable from
// `carina.dart` names the facet. This is a source-level assertion, not a
// measurement; Phase 31 measures the binary.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Every `.dart` file under [directory], recursively.
  List<File> dartFiles(String directory) => Directory(directory)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();

  test('no file outside the facet references it', () {
    final offenders = [
      for (final file in dartFiles('lib/src'))
        if (!file.path.contains('lib/src/opds/') &&
            file.readAsStringSync().contains('src/opds/'))
          file.path,
    ];

    expect(
      offenders,
      isEmpty,
      reason:
          'OPDS is opt-in: a facet file reached from anywhere else in '
          'lib/src/ would be in every app\'s graph:\n${offenders.join('\n')}',
    );
  });

  test('the root library does not export the facet', () {
    expect(File('lib/carina.dart').readAsStringSync(), isNot(contains('opds')));
  });

  test('every file in the facet is exported by the barrel', () {
    final barrel = File('lib/opds.dart').readAsStringSync();
    final missing = [
      for (final file in dartFiles('lib/src/opds'))
        if (!barrel.contains(
          "export 'src/opds/${file.uri.pathSegments.last}';",
        ))
          file.path,
    ];

    expect(
      missing,
      isEmpty,
      reason:
          'A facet symbol unreachable through the barrel is unreachable, full '
          'stop:\n${missing.join('\n')}',
    );
  });

  test('the barrel exports nothing that is not there', () {
    final exported = RegExp(r"export 'src/opds/([a-z_]+\.dart)';")
        .allMatches(File('lib/opds.dart').readAsStringSync())
        .map((m) => m.group(1)!)
        .toList();

    expect(exported, isNotEmpty);
    for (final name in exported) {
      expect(File('lib/src/opds/$name').existsSync(), isTrue, reason: name);
    }
  });
}
