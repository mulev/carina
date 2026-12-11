import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'config_emitter.dart';

/// Writes [app]'s `lib/carina.g.dart` from the `carina.yaml` on disk.
///
/// Two callers, and the second is why this is not inlined in `carina
/// generate`: `carina new` must leave an app whose own doctor passes, and a
/// tree with no generated config fails it on the first check.
///
/// Throws [CarinaSchemaError] when the file on disk does not parse. The caller
/// decides what to print — a command reports it, a scaffold run lets it abort
/// the generation that produced it.
void writeGeneratedConfig(TargetApp app) {
  final bytes = File(app.carinaYaml).readAsStringSync();
  final yaml = CarinaYaml.parse(bytes, path: app.carinaYaml);
  File(app.generatedConfig)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(
      emitGeneratedConfig(
        yaml,
        sourceDigest: sha256.convert(utf8.encode(bytes)).toString(),
      ),
    );
}
