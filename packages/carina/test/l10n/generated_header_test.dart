// A missing l10n_header.txt produces no error of its own: gen-l10n simply
// writes the files without it, and the only symptom is a coverage number that
// collapses weeks later under 850 KB of generated string getters. This is the
// positive control for it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every generated localization file opts out of coverage', () {
    final generated =
        Directory('lib/l10n')
            .listSync()
            .whereType<File>()
            .where(
              (f) =>
                  f.uri.pathSegments.last.startsWith('carina_localizations') &&
                  f.path.endsWith('.dart'),
            )
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

    expect(
      generated,
      hasLength(50),
      reason:
          'gen-l10n writes one file per language plus the base class: 49 '
          'languages (pt_BR and zh_TW share their language file) + 1',
    );

    final missing = generated
        .where(
          (f) => !f.readAsStringSync().startsWith('// coverage:ignore-file'),
        )
        .map((f) => f.uri.pathSegments.last)
        .toList();

    expect(
      missing,
      isEmpty,
      reason:
          'These generated files do not open with `// coverage:ignore-file`, '
          'so l10n.yaml lost its header-file entry:\n${missing.join('\n')}',
    );
  });
}
