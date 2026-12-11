// Adapted from fablum's test/features/opds/no_catalog_name_in_feature_test.dart.
//
// The donor guards one thing — that no host name decides anything — because
// fablum's catalog feature is allowed to know OPDS. Carina's is not: the feed
// contract is protocol-shaped and OPDS is one dialect Phase 22 supplies, so
// this guard is widened to the whole vocabulary. A line of code under
// `lib/src/catalog/` that names a host, a dialect or a media type is the
// boundary leaking, and it is cheaper to fail here than to discover it when a
// second dialect arrives. `lib/src/opds/` is allowed to say OPDS — it is the
// dialect — so there the guard forbids only a catalog's own name.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Every `.dart` file under [directory] read as code: full-line comments are
  /// dropped, so prose naming the donor never trips an assertion.
  List<({String path, int line, String text})> codeLines(String directory) => [
    for (final file
        in Directory(directory)
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart')))
      ...() {
        final lines = file.readAsLinesSync();
        return [
          for (var i = 0; i < lines.length; i++)
            if (!lines[i].trimLeft().startsWith('//') &&
                !lines[i].trimLeft().startsWith('///'))
              (path: file.path, line: i + 1, text: lines[i]),
        ];
      }(),
  ];

  String report(Iterable<({String path, int line, String text})> offenders) =>
      offenders.map((o) => '${o.path}:${o.line}: ${o.text.trim()}').join('\n');

  const facet = 'lib/src/catalog';
  const opdsFacet = 'lib/src/opds';

  test('no code line names a host', () {
    // Any dotted name followed by a path or quote end: an address is the one
    // thing a protocol contract can never carry, because the next app's source
    // lives somewhere else entirely.
    final host = RegExp(
      r"'[^']*\b[a-z0-9-]+\.(com|org|net|io|dev)\b",
      caseSensitive: false,
    );
    final offenders = codeLines(
      facet,
    ).where((line) => host.hasMatch(line.text));

    expect(
      offenders,
      isEmpty,
      reason:
          'A source address belongs to the app that saved it, never to '
          'carina:\n${report(offenders)}',
    );
  });

  test('no code line names a dialect', () {
    final dialect = RegExp(r'\b(opds|gutenberg)\b', caseSensitive: false);
    final offenders = codeLines(
      facet,
    ).where((line) => dialect.hasMatch(line.text));

    expect(
      offenders,
      isEmpty,
      reason:
          'OPDS is one dialect of this contract and Phase 22 supplies it. '
          'Route through CatalogCapabilities.sourceDialect, which carina '
          'stores and never reads:\n${report(offenders)}',
    );
  });

  test('no code line under the OPDS facet names a catalog', () {
    final catalog = RegExp(r'\bgutenberg\b', caseSensitive: false);
    final offenders = codeLines(
      opdsFacet,
    ).where((line) => catalog.hasMatch(line.text));

    expect(
      offenders,
      isEmpty,
      reason:
          'A catalog\'s own habits are the app\'s, registered through the '
          'dialects parameter. Carina ships the standard reading and the '
          'seam:\n${report(offenders)}',
    );
  });

  test('no code line names a media type', () {
    // The four the donor's own format table was built on. A framework that
    // ships any of them has decided what an app may hold, which is what the
    // ItemKind registry exists to leave to the app.
    final mediaType = RegExp(
      r'''['"][^'"]*(epub|pdf|audio/|atom\+xml)''',
      caseSensitive: false,
    );
    final offenders = codeLines(
      facet,
    ).where((line) => mediaType.hasMatch(line.text));

    expect(
      offenders,
      isEmpty,
      reason:
          'A format table is the app\'s, declared as ItemKind. Carina reads '
          'link relations and asks the app what a media type '
          'means:\n${report(offenders)}',
    );
  });
}
