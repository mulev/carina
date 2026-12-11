import 'dart:io';

/// One test-tree file as the convention checker sees it.
typedef TestTreeFile = ({String path, String content});

/// A mockito generation spec, in either spelling.
///
/// Held as a pattern rather than a literal on purpose: this file lives in the
/// tree it scans and is not a `*_test.dart`, so a literal here would make the
/// checker report itself.
final _mockSpec = RegExp(r'@Generate(?:Nice)?Mocks\s*\(');

/// What `build_runner` appends to the file carrying the spec.
const _generatedSuffix = '.mocks.dart';

/// Every `.dart` file under [root], read, in path order.
List<TestTreeFile> readTestTree([String root = 'test']) =>
    Directory(root)
        .listSync(recursive: true)
        .whereType<File>()
        .where((entity) => entity.path.endsWith('.dart'))
        .map((file) => (path: file.path, content: file.readAsStringSync()))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

/// One message per convention breach in [files]; empty means the tree is clean.
///
/// Four rules, in the order they are reported:
///   1. no directory segment named `mocks`;
///   2. no file named `mocks.dart`;
///   3. a generation spec only inside a `*_test.dart`;
///   4. every `X.mocks.dart` has its generator `X.dart` beside it.
///
/// Rule 4 catches the orphan a rename leaves behind: `build_runner` does not
/// delete generated output when its spec moves, and a stale file keeps
/// compiling against types nothing asserts any more.
List<String> mockConventionViolations(Iterable<TestTreeFile> files) {
  final known = files.map((file) => file.path).toSet();
  final violations = <String>[];
  for (final file in files) {
    final segments = file.path.split('/');
    final name = segments.removeLast();

    if (segments.contains('mocks')) {
      violations.add(
        '${file.path}: inside a mocks/ directory. Carina keeps no '
        'shared mock tree — put the spec in the test file that needs it.',
      );
    }
    if (name == 'mocks.dart') {
      violations.add(
        '${file.path}: a shared mocks.dart. Carina keeps no global '
        'mock list — put the spec in the test file that needs it.',
      );
    }
    if (!name.endsWith('_test.dart') && _mockSpec.hasMatch(file.content)) {
      violations.add(
        '${file.path}: declares a mock spec outside a '
        '*_test.dart. The spec belongs above the main() of the test that '
        'needs it.',
      );
    }
    if (name.endsWith(_generatedSuffix)) {
      final generator =
          '${file.path.substring(0, file.path.length - _generatedSuffix.length)}'
          '.dart';
      if (!known.contains(generator)) {
        violations.add(
          '${file.path}: generated mocks with no generator '
          'beside them. Expected $generator — delete the '
          'orphan or restore its spec.',
        );
      }
    }
  }
  return violations;
}
