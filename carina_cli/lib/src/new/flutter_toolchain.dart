import 'dart:io';

import 'package:path/path.dart' as p;

import 'app_variables.dart';

/// How a command is run. `Process.run` satisfies it; a suite passes a fake and
/// reads back the argv.
///
/// [environment] is what `carina shots` sets for the driver process it
/// starts; a step that needs none passes none.
typedef ProcessRunner =
    Future<ProcessResult> Function(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
      Map<String, String>? environment,
    });

/// A toolchain step that did not succeed.
///
/// Carries the exit code so `carina new` can return it rather than reporting
/// a half-generated directory as success.
class ToolchainFailure implements Exception {
  /// Names the step, what it printed, and how it ended.
  const ToolchainFailure(this.step, this.exitCode, this.stderr);

  /// The command that failed, as a user would type it.
  final String step;

  /// What the tool exited with.
  final int exitCode;

  /// What the tool wrote to stderr.
  final String stderr;

  @override
  String toString() => '$step failed with exit code $exitCode\n$stderr';
}

/// Runs the Flutter toolchain commands a generated directory needs.
///
/// Flutter owns the platform folders and keeps them current, so `carina new`
/// asks for them rather than shipping copies that age.
class FlutterToolchain {
  /// Runs through [_run]; the default is the real process.
  const FlutterToolchain([this._run = Process.run]);

  final ProcessRunner _run;

  /// Creates the platform projects for [variables] inside [parentDirectory].
  ///
  /// The only step run from above the app: `flutter create <name>` names the
  /// directory it makes, so the app root and the working directory differ.
  Future<void> create(AppVariables variables, String parentDirectory) => _step(
    'flutter',
    [
      'create',
      '--org',
      variables.org,
      '--project-name',
      variables.appName,
      '--platforms',
      variables.platformFlag,
      variables.appName,
    ],
    p.join(parentDirectory, variables.appName),
    inDirectory: parentDirectory,
  );

  /// Links the Flutter version `[appDirectory]/.fvmrc` names.
  ///
  /// Returns whether the link is there afterwards. A machine with no `fvm`,
  /// or an install that fails, is reported rather than thrown: `carina new`
  /// keeps working on the ambient SDK, which is what every run did before.
  Future<bool> fvmInstall(String appDirectory) async {
    try {
      final result = await _run('fvm', [
        'install',
        '--skip-pub-get',
      ], workingDirectory: appDirectory);
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  /// Resolves the generated app's dependencies.
  Future<void> pubGet(String appDirectory) =>
      _step('flutter', ['pub', 'get'], appDirectory);

  /// Formats the generated tree.
  ///
  /// Not cosmetic: the app's first validator row is a format check, and
  /// conditional template blocks cannot be hand-formatted reliably.
  Future<void> format(String appDirectory) =>
      _step('dart', ['format', '.'], appDirectory);

  /// The `flutter`/`dart` to run for the app at [appRoot].
  ///
  /// `<app>/.fvm/flutter_sdk` is what `fvm install` links and what
  /// `~/.fvm-shim` and direnv both resolve; reading it here is the same
  /// answer those give, not a second mechanism. A tree without the link —
  /// no fvm on the machine — falls back to the bare name, which is what
  /// every call did before.
  ///
  /// Absolute, because `Process.run` resolves a relative executable against
  /// the child's `workingDirectory` while `File.existsSync` resolves it
  /// against this process's — and `carina new --root .` makes [appRoot]
  /// relative, so the two disagreed by exactly one path segment.
  String _executable(String tool, String appRoot) {
    final linked = p.normalize(
      p.absolute(p.join(appRoot, '.fvm', 'flutter_sdk', 'bin', tool)),
    );
    return File(linked).existsSync() ? linked : tool;
  }

  Future<void> _step(
    String executable,
    List<String> arguments,
    String appRoot, {
    String? inDirectory,
  }) async {
    final result = await _run(
      _executable(executable, appRoot),
      arguments,
      workingDirectory: inDirectory ?? appRoot,
    );
    if (result.exitCode != 0) {
      throw ToolchainFailure(
        '$executable ${arguments.join(' ')}',
        result.exitCode,
        '${result.stderr}',
      );
    }
  }
}
