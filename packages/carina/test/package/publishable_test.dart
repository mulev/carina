@Tags(['publish'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The repo checkout this package sits in: `flutter test` runs with
/// `packages/carina` as its working directory.
final String _repoRoot = Directory('../..').absolute.path;

/// The pinned SDK's `dart`, by absolute path.
///
/// `dryRun` runs in a clone under the system temp directory, and
/// `~/.fvm-shim` resolves a bare name by walking up from the child's working
/// directory — a temp tree belongs to no fvm project, so the child would be
/// the machine's global SDK, which cannot read this package's
/// `sdk: ^3.12.0`. `Platform.resolvedExecutable` is not the answer either:
/// under `flutter test` it is `flutter_tester`, not a Dart CLI. `.fvm` lives
/// at the repo root.
///
/// Three lines rather than `carina_cli`'s `toolPath`: this package is
/// published to pub.dev, and a path dev-dependency on the CLI to share a test
/// constant is exactly what the suite below exists to keep out of its
/// pubspec.
final String _dart = () {
  final linked = File('$_repoRoot/.fvm/flutter_sdk/bin/dart');
  return linked.existsSync() ? linked.path : 'dart';
}();

/// Every package this repo publishes, by directory under `packages/`.
const _packages = [
  'carina',
  'carina_cli',
  'carina_shots',
  'carina_iap',
  'carina_firebase',
];

/// A clean checkout of HEAD in a throwaway directory.
///
/// Clean, because `dart pub publish` counts uncommitted edits as a warning and
/// would fail this suite for the unrelated reason that someone is mid-change.
/// A git checkout rather than a `git archive` export, because pub applies
/// every `.gitignore` and `.pubignore` from the git root down to the package:
/// a root `.pubignore` once hid `carina_shots/pubspec.yaml` exactly that way,
/// and a copy without `.git` does not reproduce it (phase 1 slice, E2).
Directory cleanTree() {
  final target = Directory.systemTemp.createTempSync('carina_publish_');
  addTearDown(() {
    if (target.existsSync()) target.deleteSync(recursive: true);
  });
  final cloned = Process.runSync('git', [
    'clone',
    '--quiet',
    '--shared',
    _repoRoot,
    target.path,
  ]);
  expect(cloned.exitCode, 0, reason: '${cloned.stderr}');
  return target;
}

/// `dart pub publish --dry-run` in [package], both streams.
Future<String> dryRun(Directory package) async {
  final result = await Process.run(_dart, [
    'pub',
    'publish',
    '--dry-run',
  ], workingDirectory: package.path);
  final output = '${result.stdout}${result.stderr}';
  expect(result.exitCode, 0, reason: output);
  return output;
}

/// The archive tree `dry-run` printed, as POSIX paths.
///
/// pub draws it with box characters and indentation rather than full paths, so
/// the depth of each row is what says where it belongs.
List<String> archivePaths(String output) {
  final rows = output
      .split('\n')
      .skipWhile((line) => !line.startsWith('Publishing '));
  final stack = <String>[];
  final paths = <String>[];
  for (final row in rows) {
    final match = RegExp(
      r'^([│ ]*)(?:├──|└──) (.+?)( \(.*\))?$',
    ).firstMatch(row);
    if (match == null) continue;
    final depth = match.group(1)!.length ~/ 4;
    stack
      ..removeRange(depth.clamp(0, stack.length), stack.length)
      ..add(match.group(2)!);
    paths.add(stack.join('/'));
  }
  return paths;
}

/// pana's own JSON report for the package at [path].
Future<Map<String, Object?>> pana(String path) async {
  final result = await Process.run(_dart, [
    'pub',
    'global',
    'run',
    'pana',
    '--no-warning',
    '--json',
    path,
  ]);
  expect(
    result.exitCode,
    0,
    reason: 'pana failed; is it activated?\n${result.stderr}',
  );
  // pana prints progress on stderr and one JSON document on stdout.
  return jsonDecode(result.stdout as String) as Map<String, Object?>;
}

void main() {
  for (final package in _packages) {
    test(
      '$package publishes from its own directory',
      () async {
        await dryRun(Directory('${cleanTree().path}/packages/$package'));
      },
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }

  // The positive control: an ignore file above a package must fail the dry
  // run the way it failed `cd carina_shots && dart pub publish` before the
  // packages/ layout. A harness that passes here sees less than a release.
  test(
    'a parent ignore file that hides a package fails',
    () async {
      final tree = cleanTree();
      File(
        '${tree.path}/.pubignore',
      ).writeAsStringSync('packages/carina_shots/\n');
      final result = await Process.run(_dart, [
        'pub',
        'publish',
        '--dry-run',
      ], workingDirectory: '${tree.path}/packages/carina_shots');
      expect(result.exitCode, isNot(0));
      expect(
        '${result.stdout}${result.stderr}',
        contains('The pubspec is hidden'),
      );
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'the archive carries the example and not its platform projects',
    () async {
      final paths = archivePaths(
        await dryRun(Directory('${cleanTree().path}/packages/carina')),
      );

      expect(paths, isNotEmpty, reason: 'the dry-run tree did not parse');
      expect(paths, contains('example/lib/main.dart'));
      expect(paths, contains('example/pubspec.yaml'));
      for (final excluded in [
        'example/android',
        'example/ios',
        'example/build',
        'example/.dart_tool',
        'example/scripts',
        'example/pubspec_overrides.yaml',
        'example/validate',
        'example/validators.conf',
        'test/docs',
      ]) {
        expect(
          paths.where(
            (path) => path == excluded || path.startsWith('$excluded/'),
          ),
          isEmpty,
          reason: '$excluded would ship in every consumer download',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'carina scores with no licence deduction',
    () async {
      final report = await pana('${cleanTree().path}/packages/carina');
      final scoring = report['report']! as Map<String, Object?>;
      final sections = (scoring['sections']! as List<Object?>)
          .cast<Map<String, Object?>>();

      // pana has exactly five sections; fewer means the report did not parse.
      expect(sections, hasLength(greaterThanOrEqualTo(5)));

      final convention = sections.firstWhere((s) => s['id'] == 'convention');
      expect(
        convention['grantedPoints'],
        convention['maxPoints'],
        reason:
            'the OSI-approved-license subsection is worth 10 of these 30:\n'
            '${convention['summary']}',
      );

      final granted = sections.fold<int>(
        0,
        (sum, s) => sum + (s['grantedPoints']! as int),
      );
      final max = sections.fold<int>(
        0,
        (sum, s) => sum + (s['maxPoints']! as int),
      );
      expect(
        max - granted,
        lessThanOrEqualTo(10),
        reason: 'pana $granted/$max',
      );

      // The numbers the slice's Measurements block records.
      // ignore: avoid_print
      print(
        'pana $granted/$max; convention '
        '${convention['grantedPoints']}/${convention['maxPoints']}',
      );
    },
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
