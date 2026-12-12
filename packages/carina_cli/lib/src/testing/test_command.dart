import 'dart:io';

import 'package:args/command_runner.dart';

import '../proc/process_host.dart';
import 'all_command.dart';
import 'integration_command.dart';
import 'native_command.dart';
import 'unit_command.dart';

/// Groups the test suites under one `test` verb.
///
/// [starter] is injectable so a suite can drive every subcommand without
/// spawning a process, and [hostIsMacOS] so it can drive the iOS branch on
/// any host; both are threaded to each subcommand rather than read from a
/// global.
class TestCommand extends Command<int> {
  /// Registers every `test` subcommand.
  TestCommand({
    ProcessStarter? starter,
    Stream<ProcessSignal>? interrupts,
    bool? hostIsMacOS,
  }) {
    addSubcommand(UnitCommand(starter: starter, interrupts: interrupts));
    addSubcommand(
      NativeTestCommand(
        starter: starter,
        interrupts: interrupts,
        hostIsMacOS: hostIsMacOS,
      ),
    );
    addSubcommand(IntegrationCommand(starter: starter, interrupts: interrupts));
    addSubcommand(
      AllCommand(
        starter: starter,
        interrupts: interrupts,
        hostIsMacOS: hostIsMacOS,
      ),
    );
  }

  @override
  String get name => 'test';

  @override
  String get description =>
      "The app's test suites: Dart unit and widget tests, native unit tests, "
      'and the device-bound integration suite.';
}
