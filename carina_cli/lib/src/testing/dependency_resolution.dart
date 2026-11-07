import 'dart:io';

import 'package:path/path.dart' as p;

import '../proc/process_host.dart';
import '../proc/suite_verdict.dart';
import '../proc/tool_paths.dart';

/// Resolves an app's Dart dependencies once per invocation, by a route that
/// cannot rewrite a lock file.
///
/// Every suite in this module calls [resolveOnce] and none of them runs a
/// bare `flutter pub get`: a tracked lock is resolved strictly against itself,
/// and an untracked one is never resolved at all, because resolving a library
/// package cascades into sibling packages and rewrites locks those packages
/// track. Callers then run with `--no-pub`.
///
/// The port of `fablum/scripts/run_all_tests.sh:164-177` and
/// `run_integration_tests.sh:351-358`, which are the same four branches
/// written twice.
class DependencyResolution {
  /// `starter` is where `git` and `flutter` come from; one instance per CLI
  /// invocation, which is what makes resolution happen once.
  DependencyResolution({required this._starter});

  /// The label a failed resolution reports under.
  static const label = 'Dependencies';

  final ProcessStarter _starter;

  Future<SuiteVerdict?>? _done;

  /// Resolves on the first call; every later call awaits that same answer.
  ///
  /// Returns `null` once the tree is resolved. A non-null verdict is the
  /// caller's: abort the suite with it rather than running anything.
  ///
  /// The future is cached rather than the value, so concurrent callers share
  /// one resolution instead of racing two `flutter pub get` runs on one
  /// `.dart_tool/package_config.json` — the race
  /// `run_integration_tests.sh:343-345` documents.
  Future<SuiteVerdict?> resolveOnce({required String appRoot}) =>
      _done ??= _resolve(appRoot);

  Future<SuiteVerdict?> _resolve(String appRoot) async {
    if (await _lockIsTracked(appRoot)) {
      final enforced = await capture(
        _starter,
        toolPath('flutter', appRoot),
        const ['pub', 'get', '--enforce-lockfile'],
        workingDirectory: appRoot,
      );
      if (enforced.exitCode == 0) return null;
      // Strict resolution fails loud on drift rather than silently
      // downgrading a dependency under the wrong SDK
      // (`run_all_tests.sh:158-160`). Its output is the only thing that
      // explains the failure, so it is printed here and nowhere else.
      final problem =
          'flutter pub get --enforce-lockfile failed in $appRoot — the '
          'tracked pubspec.lock does not resolve against this SDK';
      stderr
        ..write(enforced.stdout)
        ..write(enforced.stderr)
        ..writeln('carina test: $problem');
      return SuiteVerdict.notRun(label, problem, exitCode: enforced.exitCode);
    }
    if (File(
      p.join(appRoot, '.dart_tool', 'package_config.json'),
    ).existsSync()) {
      return null;
    }
    // Nothing is spawned in this branch — not even `flutter`. Resolving an
    // untracked lock is the bug it exists to prevent
    // (`run_all_tests.sh:160-163`).
    final problem =
        'dependencies not resolved in $appRoot — resolve them the usual way '
        'for this project, then review and commit any lock changes '
        'intentionally (resolving can also update sibling package locks)';
    stderr.writeln('carina test: $problem');
    return SuiteVerdict.notRun(label, problem);
  }

  /// Whether git tracks this app's `pubspec.lock`.
  ///
  /// A tree that is not a git repository, and a machine with no `git`, answer
  /// the same as an untracked lock: both mean "no tracked lock to enforce".
  /// That is `2>/dev/null` in the shell, and here it is [capture] reporting a
  /// missing tool as a non-zero exit rather than as an exception.
  Future<bool> _lockIsTracked(String appRoot) async =>
      (await capture(_starter, 'git', const [
        'ls-files',
        '--error-unmatch',
        'pubspec.lock',
      ], workingDirectory: appRoot)).exitCode ==
      0;
}
