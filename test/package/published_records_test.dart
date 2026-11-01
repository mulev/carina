import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Records carina builds and an app only reads, with the reason each one is
/// carina's to widen. Adding a line here is the deliberate act the rule asks
/// for.
const allowedRecords = <String, String>{
  'DuplicateMatch':
      "carina's scan produces it; an app reads the item and the confidence.",
  'ProcessingJob': 'carina assembles it to cross the isolate boundary.',
  'ProcessedFile': "the runner's own answer to the pipeline.",
  'CarinaBootResult':
      'what bootCarina completed, read by the shell and by tests.',
  'CatalogSourceCandidate': 'the dialog hands it to the app, which reads it.',
  'CatalogItemView': 'the controller answers it; a host reads it.',
  'OpdsFeedParseRequest': 'carina builds it to send into the isolate.',
};

/// `typedef Name = ({`. The type parameter list of a generic record typedef
/// sits between the name and the `=` — `DuplicateMatch<T extends CarinaItem>`
/// is the one in the tree — and `\s` crosses the newline of a typedef broken
/// after its `=`.
final _recordTypedef = RegExp(r'(?:^|\n)typedef\s+(\w+)[^=;{]*=\s*\(\s*\{');

/// The opening line of an abstract class body.
final _abstractClass = RegExp(
  r'^abstract\s+(?:interface\s+|base\s+)?class\s+(\w+)',
  multiLine: true,
);

/// A member whose return type is an inline record: `({…}) name(` or
/// `Future<({…})> name(`.
final _recordReturn = RegExp(r'^\s*(?:Future<\s*)?\(\s*\{');

/// The literal the typedef scan must trip on.
const _typedefProbe =
    'typedef _Probe<T extends Object> = ({T item, int rank});';

/// The literal the member walk must trip on — once, on the interface and not
/// on the class implementing it.
const _returnProbe = '''
abstract interface class _Probe {
  ({String a, int b}) read(String raw);
}

class _Concrete implements _Probe {
  @override
  ({String a, int b}) read(String raw) => (a: raw, b: 0);
}
''';

void main() {
  // The scan reads `lib/` — the published library tree, barrels included —
  // and nothing else. Two boundaries, both deliberate.
  //
  // `test/` is out: a record declared in a test is built and read in the same
  // file, so no app ever constructs one and there is no seam to protect. The
  // `({String` spellings under `test/opds` are a parameter list, a case table
  // and a fixture's answer map, none of them a published type.
  //
  // The four sibling packages are out too. `carina_cli` and `carina_shots`
  // are build-time tools rather than runtime seams, so their record typedefs
  // are a separate question with a separate answer.
  final dartFiles =
      Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final sources = {
    for (final file in dartFiles) file.path: file.readAsStringSync(),
  };

  final typedefs = [
    for (final entry in sources.entries)
      for (final match in _recordTypedef.allMatches(entry.value))
        (path: entry.key, name: match.group(1)!),
  ];

  group('carina declares no record on a seam an app writes', () {
    // Both scanners are regex walks over text, so a scanner that goes blind
    // lets every rule under it pass in silence. Each one runs against a
    // literal that must trip it, and the tree-level control below proves the
    // walks reached the real files.
    test('the typedef scan trips on a record typedef', () {
      expect(_recordTypedef.firstMatch(_typedefProbe)?.group(1), '_Probe');
    });

    test(
      'the member walk trips on an interface, not on its implementation',
      () {
        expect(_recordReturns(_returnProbe).map((hit) => hit.className), [
          '_Probe',
        ]);
      },
    );

    test('the walks reach the declarations lib/ holds', () {
      final entered = sources.values
          .expand(
            (source) => _abstractClass
                .allMatches(source)
                .map((match) => match.group(1)!),
          )
          .toSet();
      expect(
        entered,
        containsAll(['CarinaItem', 'CatalogSource', 'OpdsEntryDialect']),
      );
      expect(typedefs, isNotEmpty);
    });

    for (final declaration in typedefs) {
      test('${declaration.path} declares ${declaration.name}', () {
        expect(
          allowedRecords,
          contains(declaration.name),
          reason: _typedefViolation(declaration.path, declaration.name),
        );
      });
    }

    for (final entry in sources.entries) {
      for (final hit in _recordReturns(entry.value)) {
        test('${entry.key}:${hit.line} returns an inline record', () {
          fail(_returnViolation(entry.key, hit));
        });
      }
    }

    test('the list names exactly the records lib/ declares', () {
      expect(
        typedefs.map((declaration) => declaration.name).toSet(),
        allowedRecords.keys.toSet(),
        reason:
            'the list and the tree disagree. A record deleted from lib/ is '
            'deleted from the list in the same change, or the list rots into '
            'a graveyard of reasons for records nobody ships.',
      );
    });
  });
}

/// What the suite prints when [name] is a record on a seam an app writes.
String _typedefViolation(String path, String name) =>
    '''
$path declares `typedef $name = ({…})` on a published seam.

A record is its field list, so a type an app constructs can never gain a field and can never make one optional. A seam an app implements or constructs takes a final class with a const constructor and named parameters. A record carina builds and an app only reads goes on `allowedRecords` at the top of this file, with the reason it is carina's to widen.''';

/// What the suite prints when an abstract class member returns a record.
String _returnViolation(
  String path,
  ({String className, int line, String source}) hit,
) =>
    '''
$path:${hit.line} returns an inline record from ${hit.className}, which an app implements: `${hit.source}`

An app writing this method has to spell out every field of the record it returns, so carina can never add one. Return a final class with a const constructor instead. There is no allowlist for this shape — carina never implements its own interfaces, so every hit is a seam an app writes.''';

/// Every member of an abstract class in [source] that returns an inline
/// record.
///
/// The walk tracks the class body by counting braces per line, which is where
/// its limits are: a member written with its return type and its name on
/// separate lines escapes the scan, and a brace inside a string literal or a
/// comment shifts the depth. Carina's abstract classes are interface
/// declarations whose members each fit one line, so neither case exists
/// today — and a scan that catches the common shape is worth more than no
/// scan.
List<({String className, int line, String source})> _recordReturns(
  String source,
) {
  final hits = <({String className, int line, String source})>[];
  final lines = source.split('\n');
  var className = '';
  var depth = 0;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (className.isEmpty) {
      final opened = _abstractClass.firstMatch(line);
      if (opened == null) continue;
      className = opened.group(1)!;
    } else if (depth > 0 && _recordReturn.hasMatch(line)) {
      hits.add((className: className, line: i + 1, source: line.trim()));
    }
    depth += '{'.allMatches(line).length - '}'.allMatches(line).length;
    if (depth <= 0 && line.contains('}')) {
      className = '';
      depth = 0;
    }
  }
  return hits;
}
