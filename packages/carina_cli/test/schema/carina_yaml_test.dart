import 'dart:io';

import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:test/test.dart';

/// A document with every required key, so each case can replace exactly one
/// line and assert what that line changed.
String _doc({
  String name = 'fablum',
  String version = '3.1.0',
  String bundleId = 'dev.madbunnies.fablum',
  String channelPrefix = 'dev.madbunnies.fablum',
  String organizationLine = '  organization: Mad Bunnies',
  String previousNamesLine = '  previous_names: [epist]',
  String platforms = '[ios, android]',
  String scriptsLine = '',
  String testsBlock = '',
  String subsystems = '  items: true',
  String displayNames = '{}',
}) =>
    '''
app:
  name: $name
  description: "Fablum - Epub, PDF & Audiobook Reader"
  version: $version
  display_name: Fablum
  display_names: $displayNames
  bundle_id: $bundleId
  application_id: dev.madbunnies.fablum
  channel_prefix: $channelPrefix
  user_agent: "Fablum/3.1.0"
  support_email: support@madbunnies.dev
  homepage: https://madbunnies.dev/apps/fablum/
$organizationLine
$previousNamesLine

platforms: $platforms
$scriptsLine
$testsBlock

icons:
  android: "launcher_icon"

splash:
  color: "#FFFFFF"

subsystems:
$subsystems
''';

void main() {
  group('CarinaYaml.parse', () {
    test('exposes every app field of the fixture document', () {
      final source = File(
        'test/fixtures/sample_app/carina.yaml',
      ).readAsStringSync();

      final yaml = CarinaYaml.parse(source, path: 'carina.yaml');

      expect(yaml.app.name, 'fablum');
      expect(yaml.app.description, 'Fablum - Epub, PDF & Audiobook Reader');
      expect(yaml.app.version, '3.1.0');
      expect(yaml.app.displayName, 'Fablum');
      expect(yaml.app.displayNames, isEmpty);
      expect(yaml.app.bundleId, 'dev.madbunnies.fablum');
      expect(yaml.app.applicationId, 'dev.madbunnies.fablum');
      expect(yaml.app.channelPrefix, 'dev.madbunnies.fablum');
      expect(yaml.app.userAgent, startsWith('Fablum/3.1.0 (+https://'));
      expect(yaml.app.supportEmail, 'support@madbunnies.dev');
      expect(yaml.app.homepage, 'https://madbunnies.dev/apps/fablum/');
      expect(yaml.app.organization, 'Mad Bunnies');
      expect(yaml.app.previousNames, ['epist']);
      expect(yaml.platforms, {'ios', 'android'});
      expect(yaml.scripts, isEmpty);
      expect(yaml.subsystems, contains('viewer'));
      // The fixture declares no `tests:`, so this is the default block.
      expect(yaml.tests.gradleUnitTask, ':app:testDebugUnitTest');
      expect(yaml.tests.flavor, isNull);
    });

    test('reads a populated display_names map', () {
      final yaml = CarinaYaml.parse(
        _doc(displayNames: '{de: Fablum, "pt-BR": Fablum}'),
        path: 'carina.yaml',
      );

      expect(yaml.app.displayNames, {'de': 'Fablum', 'pt-BR': 'Fablum'});
    });

    test('rejects a display_names key that is not BCP-47 shaped', () {
      expect(
        () => CarinaYaml.parse(
          _doc(displayNames: '{german: Fablum}'),
          path: 'carina.yaml',
        ),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'message',
            contains('german'),
          ),
        ),
      );
    });

    test('rejects an unknown subsystem, naming the key and the file', () {
      expect(
        () => CarinaYaml.parse(
          _doc(subsystems: '  readre: true'),
          path: 'app/carina.yaml',
        ),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'message',
            allOf(contains('readre'), contains('app/carina.yaml')),
          ),
        ),
      );
    });

    test('keeps only the subsystems set to true', () {
      final yaml = CarinaYaml.parse(
        _doc(subsystems: '  items: true\n  images: false'),
        path: 'carina.yaml',
      );

      expect(yaml.subsystems, {'items'});
    });

    test('rejects an unknown platform', () {
      expect(
        () => CarinaYaml.parse(
          _doc(platforms: '[ios, fuchsia]'),
          path: 'carina.yaml',
        ),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('reads a declared scripts list', () {
      final yaml = CarinaYaml.parse(
        _doc(scriptsLine: 'scripts: [runners, native]'),
        path: 'carina.yaml',
      );

      expect(yaml.scripts, {'runners', 'native'});
    });

    test('an absent scripts key is the empty set', () {
      final yaml = CarinaYaml.parse(_doc(), path: 'carina.yaml');

      expect(yaml.scripts, isEmpty);
    });

    test('rejects an unknown script facet, naming the known set', () {
      expect(
        () => CarinaYaml.parse(
          _doc(scriptsLine: 'scripts: [runnerz]'),
          path: 'carina.yaml',
        ),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'message',
            allOf(
              contains('scripts'),
              contains('runnerz'),
              contains('runners, native'),
            ),
          ),
        ),
      );
    });

    test('rejects the retired integration facet', () {
      expect(
        () => CarinaYaml.parse(
          _doc(scriptsLine: 'scripts: [integration]'),
          path: 'carina.yaml',
        ),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'message',
            allOf(contains('integration'), contains('runners, native')),
          ),
        ),
      );
    });

    test('rejects a scripts value that is not a list', () {
      expect(
        () => CarinaYaml.parse(
          _doc(scriptsLine: 'scripts: runners'),
          path: 'carina.yaml',
        ),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'message',
            contains('must be a list'),
          ),
        ),
      );
    });

    test('a declared tests block reaches CarinaYaml.tests', () {
      final yaml = CarinaYaml.parse(
        _doc(testsBlock: 'tests:\n  flavor: fixtures'),
        path: 'carina.yaml',
      );

      expect(yaml.tests.flavor, 'fixtures');
    });

    test('rejects an app name that is not a Dart package name', () {
      expect(
        () => CarinaYaml.parse(_doc(name: 'my-app'), path: 'carina.yaml'),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('rejects a bundle id without a dot', () {
      expect(
        () => CarinaYaml.parse(_doc(bundleId: 'fablum'), path: 'carina.yaml'),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('rejects a two-part version', () {
      expect(
        () => CarinaYaml.parse(_doc(version: '3.1'), path: 'carina.yaml'),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('accepts a version with a build number', () {
      final yaml = CarinaYaml.parse(_doc(version: '1.0.0+14'), path: 'c.yaml');

      expect(yaml.app.version, '1.0.0+14');
    });

    test('rejects a channel prefix that ends in a slash', () {
      expect(
        () => CarinaYaml.parse(
          _doc(channelPrefix: 'dev.madbunnies.fablum/'),
          path: 'carina.yaml',
        ),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('rejects the flutter create organization placeholder', () {
      expect(
        () => CarinaYaml.parse(
          _doc(organizationLine: '  organization: com.example'),
          path: 'carina.yaml',
        ),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'message',
            contains('com.example'),
          ),
        ),
      );
    });

    test('rejects a missing organization', () {
      expect(
        () => CarinaYaml.parse(_doc(organizationLine: ''), path: 'carina.yaml'),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('defaults previous_names to an empty list', () {
      final yaml = CarinaYaml.parse(
        _doc(previousNamesLine: ''),
        path: 'carina.yaml',
      );

      expect(yaml.app.previousNames, isEmpty);
    });

    test('rejects a previous name equal to the current name', () {
      expect(
        () => CarinaYaml.parse(
          _doc(previousNamesLine: '  previous_names: [fablum]'),
          path: 'carina.yaml',
        ),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('rejects an empty previous name', () {
      expect(
        () => CarinaYaml.parse(
          _doc(previousNamesLine: '  previous_names: [""]'),
          path: 'carina.yaml',
        ),
        throwsA(isA<CarinaSchemaError>()),
      );
    });

    test('names the missing section rather than throwing a TypeError', () {
      expect(
        () => CarinaYaml.parse('platforms: [ios]\n', path: 'carina.yaml'),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'message',
            contains('app'),
          ),
        ),
      );
    });

    test('round-trips icons and splash, nested maps included', () {
      final source = File(
        'test/fixtures/sample_app/carina.yaml',
      ).readAsStringSync();

      final yaml = CarinaYaml.parse(source, path: 'carina.yaml');

      expect(yaml.icons['android'], 'launcher_icon');
      expect(yaml.icons['min_sdk_android'], 21);
      expect(yaml.icons['web'], {
        'generate': true,
        'image_path': 'assets/logo_icon_app.png',
      });
      expect(yaml.splash['color'], '#FFFFFF');
      expect(yaml.splash['web'], false);
      expect(yaml.splash['android_12'], {
        'color': '#FFFFFF',
        'color_dark': '#000000',
        'image': 'assets/logo_icon.png',
        'image_dark': 'assets/logo_icon.png',
      });
    });
  });
}
