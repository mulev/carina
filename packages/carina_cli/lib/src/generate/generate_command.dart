import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'generated_config_file.dart';

/// Writes the emitted config into the consuming app's `lib/carina.g.dart`.
class GenerateCommand extends Command<int> {
  @override
  String get name => 'generate';

  @override
  String get description =>
      "Write the app's lib/carina.g.dart from its carina.yaml.";

  @override
  int run() {
    final app = TargetApp.at(globalResults!['root']! as String);
    if (!File(app.carinaYaml).existsSync()) {
      print('no carina.yaml at ${app.root}; nothing to generate');
      return 1;
    }

    try {
      writeGeneratedConfig(app);
    } on CarinaSchemaError catch (error) {
      print(error);
      return 1;
    }
    print('wrote ${app.generatedConfig}');
    return 0;
  }
}
