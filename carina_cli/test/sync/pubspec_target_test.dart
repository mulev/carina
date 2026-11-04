import 'dart:io';

import 'package:carina_cli/src/sync/pubspec_target.dart';
import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../helpers/sample_app.dart';

void main() {
  group('PubspecTarget', () {
    const target = PubspecTarget();

    test('is present whenever the app has a pubspec', () {
      final app = copyAppTree();

      expect(target.isPresent(app), isTrue);
      expect(target.id, 'pubspec');
      File(app.pubspec).deleteSync();
      expect(target.isPresent(app), isFalse);
    });

    test('writes the name, the description and the version', () {
      final app = copyAppTree();
      renameToKomiro(app);
      editFile(app.carinaYaml, 'version: 3.1.0', 'version: 3.2.0');

      applyChanges(target.apply(app, configOf(app)));

      final pubspec = loadYaml(File(app.pubspec).readAsStringSync()) as YamlMap;
      expect(pubspec['name'], 'komiro');
      expect(pubspec['description'], 'Komiro - Epub, PDF & Audiobook Reader');
      expect(pubspec['version'], '3.2.0');
    });

    test('keeps a build number carina.yaml does not declare', () {
      // Regression: a release job or a pre-push hook owns the build number.
      // Projecting `3.2.0` over `3.1.0+41` used to walk it back to no build
      // at all, and the next archive shipped under the older label.
      final app = copyAppTree();
      editFile(app.pubspec, 'version: 3.1.0', 'version: 3.1.0+41');
      editFile(app.carinaYaml, 'version: 3.1.0', 'version: 3.2.0');

      applyChanges(target.apply(app, configOf(app)));

      final pubspec = loadYaml(File(app.pubspec).readAsStringSync()) as YamlMap;
      expect(pubspec['version'], '3.2.0+41');
    });

    test('a declared build number wins over the one on disk', () {
      final app = copyAppTree();
      editFile(app.pubspec, 'version: 3.1.0', 'version: 3.1.0+41');
      editFile(app.carinaYaml, 'version: 3.1.0', 'version: 3.2.0+7');

      applyChanges(target.apply(app, configOf(app)));

      final pubspec = loadYaml(File(app.pubspec).readAsStringSync()) as YamlMap;
      expect(pubspec['version'], '3.2.0+7');
    });

    test('projects the icons and splash blocks from carina.yaml', () {
      final app = copyAppTree();
      renameToKomiro(app);
      editFile(
        app.carinaYaml,
        'adaptive_icon_background: "#E8F0FE"',
        'adaptive_icon_background: "#123456"',
      );

      applyChanges(target.apply(app, configOf(app)));

      final pubspec = loadYaml(File(app.pubspec).readAsStringSync()) as YamlMap;
      final icons = pubspec['flutter_launcher_icons'] as YamlMap;
      expect(icons['adaptive_icon_background'], '#123456');
      expect(icons['android'], 'launcher_icon');
      expect((icons['web'] as YamlMap)['generate'], isTrue);
      final splash = pubspec['flutter_native_splash'] as YamlMap;
      expect(splash['color'], '#FFFFFF');
      expect(
        (splash['android_12'] as YamlMap)['image'],
        'assets/logo_icon.png',
      );
    });

    test('keeps every comment and the key order', () {
      final app = copyAppTree();
      renameToKomiro(app);
      final keysBefore =
          (loadYaml(File(app.pubspec).readAsStringSync()) as YamlMap).keys
              .toList();

      applyChanges(target.apply(app, configOf(app)));

      final source = File(app.pubspec).readAsStringSync();
      expect(source, contains('  # Main dependency\n'));
      expect(
        source,
        contains(
          '  # Floor for the sqlite3 build hook\'s shared asset cache; see\n'
          '  # docs/04-development/dependencies.md\n',
        ),
      );
      expect(
        source,
        contains('    # Integration test fixtures — excluded from every build'),
      );
      expect((loadYaml(source) as YamlMap).keys.toList(), keysBefore);
    });

    test('a pubspec gains the icons block and the supported toolchain', () {
      final app = copyAppTree();
      renameToKomiro(app);
      File(app.pubspec).writeAsStringSync(
        'name: fablum\n'
        'description: "old"\n'
        'version: 1.0.0\n'
        'environment:\n'
        '  sdk: ^3.9.0\n',
      );

      applyChanges(target.apply(app, configOf(app)));

      final pubspec = loadYaml(File(app.pubspec).readAsStringSync()) as YamlMap;
      expect(pubspec['flutter_launcher_icons'], isA<YamlMap>());
      expect(pubspec['flutter_native_splash'], isA<YamlMap>());
      final environment = pubspec['environment'] as YamlMap;
      expect(environment['sdk'], SupportedToolchain.dartSdk);
      expect(environment['flutter'], SupportedToolchain.flutterConstraint);
    });

    test('a pubspec with no environment block gains the whole block', () {
      final app = copyAppTree();
      File(app.pubspec).writeAsStringSync(
        'name: fablum\n'
        'description: "old"\n'
        'version: 1.0.0\n',
      );

      applyChanges(target.apply(app, configOf(app)));

      final environment =
          (loadYaml(File(app.pubspec).readAsStringSync())
                  as YamlMap)['environment']
              as YamlMap;
      expect(environment['sdk'], SupportedToolchain.dartSdk);
      expect(environment['flutter'], SupportedToolchain.flutterConstraint);
    });

    test('a Flutter floor older than the supported one is corrected', () {
      final app = copyAppTree();
      editFile(
        app.pubspec,
        'environment:\n  sdk: ^3.12.0',
        'environment:\n  sdk: ^3.12.0\n  flutter: ">=3.0.0"',
      );

      applyChanges(target.apply(app, configOf(app)));

      final environment =
          (loadYaml(File(app.pubspec).readAsStringSync())
                  as YamlMap)['environment']
              as YamlMap;
      expect(environment['flutter'], SupportedToolchain.flutterConstraint);
      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });

    test('a second run produces no writes', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });
  });
}
