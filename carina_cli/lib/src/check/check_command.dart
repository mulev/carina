import 'dart:io';

import 'package:args/command_runner.dart';

import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../proc/suite_runner.dart';
import 'static_check.dart';

/// Groups the gates an app runs without a device under one `check` verb.
///
/// [starter] is injectable so a suite can drive the subcommands without
/// spawning anything; it is threaded down rather than read from a global.
class CheckCommand extends Command<int> {
  /// Registers every `check` subcommand.
  CheckCommand({ProcessStarter? starter}) {
    addSubcommand(CheckStaticCommand(starter: starter));
  }

  @override
  String get name => 'check';

  @override
  String get description =>
      'The gates that need no device: formatting, static analysis.';
}

/// Formats the files git tracks, then analyzes, one package at a time.
///
/// ```sh
/// carina check static --root ../fablum
/// ```
class CheckStaticCommand extends Command<int> {
  /// Registers the option surface. [starter] is injectable so a suite can
  /// drive the whole command without a toolchain.
  CheckStaticCommand({ProcessStarter? starter})
    : _starter = starter ?? Process.start {
    argParser.addMultiOption(
      'package',
      help:
          'Check this package directory, relative to --root. Repeatable. '
          'Default: the root itself.',
    );
  }

  final ProcessStarter _starter;

  @override
  String get name => 'static';

  @override
  String get description =>
      'Format the Dart files git tracks, then analyze the package.';

  @override
  String get invocation => 'carina check static [--package <dir>]';

  @override
  Future<int> run() async {
    final root = globalResults!['root']! as String;
    final packages = argResults!.multiOption('package');
    return runStaticCheck(
      root: root,
      packages: packages.isEmpty ? const ['.'] : packages,
      starter: _starter,
      runner: SuiteRunner(
        starter: _starter,
        log: RunLog.create(appRoot: root, kind: 'static'),
      ),
    );
  }
}
