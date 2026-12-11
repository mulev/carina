import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Records carina builds and an app only reads, with the reason each one is
/// carina's to widen. A record a member answers is keyed `Class.member`.
/// Adding a line here is the deliberate act the rule asks for.
const allowedRecords = <String, String>{
  'DuplicateMatch':
      "carina's scan produces it; an app reads the item and the confidence.",
  'ProcessingJob': 'carina assembles it to cross the isolate boundary.',
  'ProcessedFile': "the runner's own answer to the pipeline.",
  'CarinaBootResult':
      'what bootCarina completed, read by the shell and by tests.',
  'CatalogSourceCandidate': 'the dialog hands it to the app, which reads it.',
  'CatalogItemView': 'the controller answers it; a host reads it.',
  'CatalogEntryDetail.fetch':
      'carina unions the detail responses; the page reads the row and the '
      'feed. The class is abstract final, so no app writes the member.',
};

/// One member's record return, as the walk below found it.
typedef _RecordMember = ({
  String className,
  String? member,
  int line,
  String source,
  bool appWrites,
});

/// `typedef Name<…> = <right-hand side>;`. The type parameter list sits
/// between the name and the `=` — `DuplicateMatch<T extends CarinaItem>` is
/// the one in the tree — and neither negated class stops at a newline, so a
/// typedef broken before or after its `=` still matches whole.
final _typedef = RegExp(r'(?:^|\n)typedef\s+(\w+)[^=;]*=([^;]*);');

/// The parameter list of a `Function` type: the one pair of parentheses a
/// type can hold that is not a record. `void Function({int page})` takes a
/// named parameter, it does not answer a record.
final _functionParameters = RegExp(r'\bFunction\s*(?:<[^>]*>)?\s*\(');

/// The opening line of a declaration whose members carina publishes: an
/// interface or base class an app implements, a mixin an app applies, or an
/// `abstract final class`, which no app can implement and whose statics it
/// can only call. Group 1 is the `final` of that last shape, group 2 the
/// name.
final _declaration = RegExp(
  r'^(?:abstract\s+(?:interface\s+|base\s+|(final)\s+)?class'
  r'|(?:base\s+)?mixin(?:\s+class)?)\s+(\w+)',
  multiLine: true,
);

/// A member whose return type holds an inline record, `static` or not and
/// behind any run of generic wrappers: `({…}) name(`, `Future<({…})?> name(`,
/// `static Stream<List<({…})>> name(`. Group 1 is the member's name when it
/// shares the line with its return type.
final _recordReturn = RegExp(
  r'(?:^|[{;])\s*(?:static\s+)?(?:\w+<\s*)*\(\s*\{[^}]*\}\s*\)[?>]*\s*(\w+)?',
);

/// What the typedef scan must trip on, and what it must leave alone. The
/// second entry is the shape `AdmissionCheck` had before this epic deleted
/// it: a record behind a wrapper, answered by a callback an app writes.
const _typedefProbes = <String, bool>{
  'typedef Probe<T extends Object> = ({T item, int rank});': true,
  'typedef Admission =\n'
          '    Future<({bool admitted, String? reason})> Function(int count);':
      true,
  'typedef Owned = Future<List<({int id})?>> Function(List<String> ids);': true,
  'typedef Pair = (int, String);': true,
  'typedef Matches = List<({int a, int b})>;': true,
  'typedef _Row = ({int id, String name});': false,
  'typedef Page = void Function({int page, String id});': false,
  'typedef Fetch = Future<void> Function(Uri url);': false,
};

/// The declarations the member walk must trip on — an interface an app
/// implements, a body written on the opening line, and an `abstract final
/// class` carina builds for — and the implementation it must leave alone.
const _returnProbe = '''
abstract interface class Probe {
  ({String a, int b}) read(String raw);
  Stream<({String id, int page})> watch();
}

abstract final class Namespace {
  static Future<({String a, int b})?> fetch(String raw) async => null;
}

abstract interface class Inline { ({int a}) go(); }

class Concrete implements Probe {
  @override
  ({String a, int b}) read(String raw) => (a: raw, b: 0);
  @override
  Stream<({String id, int page})> watch() => const Stream.empty();
}
''';

void main() {
  // The scan reads the three published runtime trees: carina's own `lib/`,
  // barrels included, and the `lib/` of `carina_firebase` and `carina_iap`,
  // its sibling packages under `packages/`, which ship to pub as app-facing
  // packages carrying the same seams.
  //
  // `test/` is out: a record declared in a test is built and read in the same
  // file, so no app ever constructs one and there is no seam to protect. The
  // `({String` spellings under `test/opds` are a parameter list, a case table
  // and a fixture's answer map, none of them a published type.
  //
  // `carina_cli` and `carina_shots` are out: build-time tools rather than
  // runtime seams. The CLI ships four public record typedefs today —
  // `ShotDeliveryResult`, `ShotProfile`, `ResolvedProfile` and
  // `ShotDriveReport` — and whether a tool's own output is a seam at all is a
  // separate question with a separate answer.
  final dartFiles = [
    for (final root in ['lib', '../carina_firebase/lib', '../carina_iap/lib'])
      ...Directory(root)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')),
  ]..sort((a, b) => a.path.compareTo(b.path));

  final sources = {
    for (final file in dartFiles) file.path: file.readAsStringSync(),
  };

  final typedefs = [
    for (final entry in sources.entries)
      for (final name in _recordTypedefs(entry.value))
        (path: entry.key, name: name),
  ];

  final members = [
    for (final entry in sources.entries)
      for (final hit in _recordReturns(entry.value))
        (path: entry.key, hit: hit),
  ];

  group('carina declares no record on a seam an app writes', () {
    // Both scanners are regex walks over text, so a scanner that goes blind
    // lets every rule under it pass in silence. Each one runs against
    // literals that must trip it and literals that must not, and the
    // tree-level control below proves the walks reached the real files.
    test('the typedef scan trips on a record, and only on a record', () {
      for (final probe in _typedefProbes.entries) {
        expect(
          _recordTypedefs(probe.key),
          probe.value ? isNotEmpty : isEmpty,
          reason: probe.key,
        );
      }
    });

    test(
      'the member walk trips on a published declaration, not on a class',
      () {
        expect(
          _recordReturns(_returnProbe).map(
            (hit) => '${_memberKey(hit)} ${hit.appWrites ? 'writes' : 'reads'}',
          ),
          [
            'Probe.read writes',
            'Probe.watch writes',
            'Namespace.fetch reads',
            'Inline.go writes',
          ],
        );
      },
    );

    test('the walks reach the declarations the published trees hold', () {
      final entered = sources.values
          .expand(
            (source) =>
                _declaration.allMatches(source).map((match) => match.group(2)!),
          )
          .toSet();
      expect(
        entered,
        containsAll([
          'CarinaItem',
          'CatalogSource',
          'OpdsEntryDialect',
          'CatalogEntryDetail',
          'CarinaFrameSafeNotifier',
        ]),
      );
      expect(typedefs, isNotEmpty);
      for (final root in ['../carina_firebase/lib', '../carina_iap/lib']) {
        expect(
          sources.keys.where((path) => path.startsWith(root)),
          isNotEmpty,
          reason: '$root went unread — the scan lost a published package.',
        );
      }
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

    for (final member in members) {
      test('${member.path}:${member.hit.line} answers an inline record', () {
        if (member.hit.appWrites) {
          fail(_returnViolation(member.path, member.hit));
        }
        expect(
          allowedRecords,
          contains(_memberKey(member.hit)),
          reason: _memberViolation(member.path, member.hit),
        );
      });
    }

    test('the list names exactly the records the trees declare', () {
      expect(
        {
          for (final declaration in typedefs) declaration.name,
          for (final member in members)
            if (!member.hit.appWrites) _memberKey(member.hit),
        },
        allowedRecords.keys.toSet(),
        reason:
            'the list and the tree disagree. A record deleted from the '
            'published trees is deleted from the list in the same change, or '
            'the list rots into a graveyard of reasons for records nobody '
            'ships.',
      );
    });
  });
}

/// The public record typedefs [source] declares, by name.
///
/// A record anywhere in the right-hand side counts, at any depth and behind
/// any wrapper: `Future<({…})> Function(int)` freezes an app's callback the
/// same way a bare record alias does. A private name is nobody's seam, so it
/// is left alone.
List<String> _recordTypedefs(String source) => [
  for (final match in _typedef.allMatches(source))
    if (!match.group(1)!.startsWith('_') &&
        match.group(2)!.replaceAll(_functionParameters, ' ').contains('('))
      match.group(1)!,
];

/// How a member's record is named on [allowedRecords].
String _memberKey(_RecordMember hit) =>
    '${hit.className}.${hit.member ?? 'line${hit.line}'}';

/// What the suite prints when [name] is a record on a seam an app writes.
String _typedefViolation(String path, String name) =>
    '''
$path declares `typedef $name` with a record in it, on a published seam.

A record is its field list, so a type an app constructs can never gain a field and can never make one optional. A seam an app implements or constructs takes a final class with a const constructor and named parameters. A record carina builds and an app only reads goes on `allowedRecords` at the top of this file, with the reason it is carina's to widen.''';

/// What the suite prints when a member an app writes answers a record.
String _returnViolation(String path, _RecordMember hit) =>
    '''
$path:${hit.line} answers an inline record from ${hit.className}, which an app implements: `${hit.source}`

An app writing this member has to spell out every field of the record it answers, so carina can never add one. Answer a final class with a const constructor instead. There is no allowlist for this shape — carina never implements its own interfaces, so every hit is a seam an app writes.''';

/// What the suite prints when a declaration no app can implement answers a
/// record nobody listed.
String _memberViolation(String path, _RecordMember hit) =>
    '''
$path:${hit.line} answers an inline record from ${hit.className}, which no app implements: `${hit.source}`

Carina builds this one and an app only reads it, so it may stay a record: put `${_memberKey(hit)}` on `allowedRecords` at the top of this file with the reason it is carina's to widen. A record an app would build instead takes a final class with a const constructor and named parameters.''';

/// Every member of a published declaration in [source] whose return type
/// holds an inline record.
///
/// The walk tracks the body by counting braces per line, which is where its
/// limits are: a return type broken across lines escapes the scan, and a
/// brace inside a string literal or a comment shifts the depth. Carina's
/// published declarations are interface and namespace declarations whose
/// members each fit one line, so neither case exists today — and a scan that
/// catches the common shape is worth more than no scan.
List<_RecordMember> _recordReturns(String source) {
  final hits = <_RecordMember>[];
  final lines = source.split('\n');
  var className = '';
  var appWrites = false;
  var depth = 0;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (className.isEmpty) {
      final opened = _declaration.firstMatch(line);
      if (opened == null) continue;
      className = opened.group(2)!;
      // An `abstract final class` is a namespace for statics: an app calls
      // them, never writes them, so its records are carina's to widen.
      appWrites = opened.group(1) == null;
    }
    final hit = _recordReturn.firstMatch(line);
    if (hit != null) {
      hits.add((
        className: className,
        member: hit.group(1),
        line: i + 1,
        source: line.trim(),
        appWrites: appWrites,
      ));
    }
    depth += '{'.allMatches(line).length - '}'.allMatches(line).length;
    if (depth <= 0 && line.contains('}')) {
      className = '';
      depth = 0;
    }
  }
  return hits;
}
