import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:crypto/crypto.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'config_emitter.dart';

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
    final source = File(app.carinaYaml);
    if (!source.existsSync()) {
      print('no carina.yaml at ${app.root}; nothing to generate');
      return 1;
    }

    final bytes = source.readAsStringSync();
    final CarinaYaml yaml;
    try {
      yaml = CarinaYaml.parse(bytes, path: app.carinaYaml);
    } on CarinaSchemaError catch (error) {
      print(error);
      return 1;
    }

    File(app.generatedConfig)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(
        emitGeneratedConfig(
          yaml,
          sourceDigest: sha256.convert(utf8.encode(bytes)).toString(),
        ),
      );
    print('wrote ${app.generatedConfig}');
    return 0;
  }
}
