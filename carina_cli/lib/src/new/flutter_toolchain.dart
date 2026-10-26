import 'dart:io';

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
  Future<void> create(AppVariables variables, String parentDirectory) =>
      _step('flutter', [
        'create',
        '--org',
        variables.org,
        '--project-name',
        variables.appName,
        '--platforms',
        variables.platformFlag,
        variables.appName,
      ], parentDirectory);

  /// Resolves the generated app's dependencies.
  Future<void> pubGet(String appDirectory) =>
      _step('flutter', ['pub', 'get'], appDirectory);

  /// Formats the generated tree.
  ///
  /// Not cosmetic: the app's first validator row is a format check, and
  /// conditional template blocks cannot be hand-formatted reliably.
  Future<void> format(String appDirectory) =>
      _step('dart', ['format', '.'], appDirectory);

  Future<void> _step(
    String executable,
    List<String> arguments,
    String workingDirectory,
  ) async {
    final result = await _run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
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
