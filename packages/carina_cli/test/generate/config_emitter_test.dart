import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/generate/config_emitter.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

const _fixtureYaml = 'test/fixtures/sample_app/carina.yaml';

/// The emitted file the carina package compiles in its own suite. Both sides
/// of the cross-package contract read this one path.
const _compiledSample =
    '../carina/test/cli/fixtures/generated_config_sample.g.dart';

void main() {
  group('emitGeneratedConfig', () {
    test('matches the sample the carina package compiles, byte for byte', () {
      final source = File(_fixtureYaml).readAsStringSync();
      final yaml = CarinaYaml.parse(source, path: _fixtureYaml);

      final emitted = emitGeneratedConfig(
        yaml,
        sourceDigest: sha256.convert(utf8.encode(source)).toString(),
      );

      expect(emitted, File(_compiledSample).readAsStringSync());
    });

    test('escapes quotes and dollar signs in a description', () {
      final yaml = CarinaYaml.parse(
        File(_fixtureYaml).readAsStringSync().replaceAll(
          'display_name: Fablum',
          r"display_name: 'It$s Fab'",
        ),
        path: _fixtureYaml,
      );

      final emitted = emitGeneratedConfig(yaml, sourceDigest: 'abc');

      expect(emitted, contains(r"const carinaAppName = 'It\$s Fab';"));
    });

    test('emits display names in sorted order whatever the YAML order', () {
      final yaml = CarinaYaml.parse(
        File(_fixtureYaml).readAsStringSync().replaceAll(
          'display_names: {}',
          'display_names: {fr: Fablum FR, de: Fablum DE}',
        ),
        path: _fixtureYaml,
      );

      final emitted = emitGeneratedConfig(yaml, sourceDigest: 'abc');

      expect(
        emitted,
        contains(
          'const carinaDisplayNames = <String, String>{\n'
          "  'de': 'Fablum DE',\n"
          "  'fr': 'Fablum FR',\n"
          '};',
        ),
      );
    });

    test('carries the digest it was handed', () {
      final source = File(_fixtureYaml).readAsStringSync();
      final yaml = CarinaYaml.parse(source, path: _fixtureYaml);
      final digest = sha256.convert(utf8.encode(source)).toString();

      final emitted = emitGeneratedConfig(yaml, sourceDigest: digest);

      expect(emitted, contains('// Digest: sha256:$digest'));
    });

    test('derives the shake channel from the channel prefix', () {
      final yaml = CarinaYaml.parse(
        File(_fixtureYaml).readAsStringSync(),
        path: _fixtureYaml,
      );

      final emitted = emitGeneratedConfig(yaml, sourceDigest: 'abc');

      expect(
        emitted,
        contains("const carinaShakeChannel = 'dev.madbunnies.fablum/shake';"),
      );
    });
  });
}
