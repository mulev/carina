@Tags(['publish'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The pinned SDK's `dart`, by absolute path.
///
/// `dryRun` runs in a `git archive` export under the system temp directory,
/// and `~/.fvm-shim` resolves a bare name by walking up from the child's
/// working directory — a temp tree belongs to no fvm project, so the child
/// would be the machine's global SDK, which cannot read this package's
/// `sdk: ^3.12.0`. `Platform.resolvedExecutable` is not the answer either:
/// under `flutter test` it is `flutter_tester`, not a Dart CLI.
///
/// Three lines rather than `carina_cli`'s `toolPath`: this package is
/// published to pub.dev, and a path dev-dependency on the CLI to share a test
/// constant is exactly what the suite below exists to keep out of its
/// pubspec.
final String _dart = () {
  final linked = File('.fvm/flutter_sdk/bin/dart').absolute;
  return linked.existsSync() ? linked.path : 'dart';
}();

/// Unpacks [treeish] into a throwaway directory and returns it.
///
/// Two reasons this runs against an export rather than the working copy.
/// `dart pub publish` counts uncommitted edits as a warning, which would fail
/// the gate for the unrelated reason that someone is mid-change. And a
/// `.pubignore` applies to subdirectories, so `carina_cli` published from
/// inside this checkout is hidden by the root file that keeps it out of
/// carina's own archive — exporting is how a release actually gets made.
Directory export(String treeish) {
  final target = Directory.systemTemp.createTempSync('carina_publish_');
  addTearDown(() {
    if (target.existsSync()) target.deleteSync(recursive: true);
  });
  final unpacked = Process.runSync('sh', [
    '-c',
    'git archive ${_quote(treeish)} | tar -x -C ${_quote(target.path)}',
  ]);
  expect(unpacked.exitCode, 0, reason: '${unpacked.stderr}');
  return target;
}

String _quote(String value) => "'${value.replaceAll("'", r"'\''")}'";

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
  test('carina publishes clean', () async {
    await dryRun(export('HEAD'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  for (final package in ['carina_cli', 'carina_shots']) {
    test('$package publishes clean', () async {
      await dryRun(export('HEAD:$package'));
    }, timeout: const Timeout(Duration(minutes: 10)));
  }

  // The two adapter packages take the long route. `export('HEAD:carina_iap')`
  // is the shorter idiom and does not work: each one carries a
  // `dependency_overrides: carina: path: ..` that an export of the package
  // directory alone leaves pointing outside itself, so version solving fails
  // before validation starts. Publishing from inside this checkout fails too,
  // because the root `.pubignore` applies to a subdirectory package root and
  // hides its pubspec and its LICENSE. Exporting the whole repo and
  // publishing from the package directory is the route a release takes — see
  // docs/04-development/dependencies.md.
  for (final package in ['carina_firebase', 'carina_iap']) {
    test('$package publishes clean', () async {
      await dryRun(Directory('${export('HEAD').path}/$package'));
    }, timeout: const Timeout(Duration(minutes: 10)));
  }

  test(
    'the archive carries the example and not its platform projects',
    () async {
      final paths = archivePaths(await dryRun(export('HEAD')));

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
        'carina_cli',
        'carina_firebase',
        'carina_iap',
        'carina_shots',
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
      final report = await pana(export('HEAD').path);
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
