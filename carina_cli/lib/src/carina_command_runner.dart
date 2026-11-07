import 'package:args/command_runner.dart';

import 'check/check_command.dart';
import 'devices/devices_command.dart';
import 'doctor/doctor_command.dart';
import 'generate/generate_command.dart';
import 'l10n/l10n_command.dart';
import 'new/new_command.dart';
import 'run/run_command.dart';
import 'shots/shots_command.dart';
import 'sync/sync_command.dart';
import 'testing/test_command.dart';

/// Registers carina's subcommands on one runner.
///
/// `--root` is global because every command answers the same question: which
/// app am I pointed at.
class CarinaCommandRunner extends CommandRunner<int> {
  /// Builds the runner the `carina` executable and the suites both drive.
  CarinaCommandRunner()
    : super('carina', 'Tooling for apps built on the Carina framework.') {
    argParser.addOption(
      'root',
      help: 'The app directory to operate on.',
      defaultsTo: '.',
    );
    this
      ..addCommand(CheckCommand())
      ..addCommand(DevicesCommand())
      ..addCommand(GenerateCommand())
      ..addCommand(DoctorCommand())
      ..addCommand(L10nCommand())
      ..addCommand(NewCommand())
      ..addCommand(RunCommand())
      ..addCommand(ShotsCommand())
      ..addCommand(SyncCommand())
      ..addCommand(TestCommand());
  }
}
