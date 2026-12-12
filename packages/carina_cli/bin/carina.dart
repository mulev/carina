import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/carina_command_runner.dart';

/// Hands the process arguments to [CarinaCommandRunner].
Future<void> main(List<String> args) async {
  try {
    exitCode = await CarinaCommandRunner().run(args) ?? 0;
  } on UsageException catch (error) {
    stderr.writeln(error);
    exitCode = 64;
  }
}
