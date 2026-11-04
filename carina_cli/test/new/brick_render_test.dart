import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../helpers/render_brick.dart';

/// Every file a default `carina new` renders. The two native test sources are
/// platform-gated and present because `--platforms` defaults to `ios,android`.
const _defaultTree = {
  '.fvmrc',
  '.gitignore',
  'CHANGELOG.md',
  'LICENSE',
  'Makefile',
  'README.md',
  'analysis_options.yaml',
  'carina.yaml',
  'carina_l10n.yaml',
  'l10n.yaml',
  'pubspec.yaml',
  'validate',
  'validators.conf',
  'android/app/src/test/kotlin/MainActivityTest.kt',
  'ios/RunnerTests/RunnerTests.swift',
  'lib/collection_screen.dart',
  'lib/item.dart',
  'lib/l10n/app_en.arb',
  'lib/main.dart',
  'scripts/build_number.sh',
  'scripts/run_all_tests.sh',
  'scripts/run_native_unit_tests.sh',
  'scripts/selftest_all_tests_runner.sh',
  'scripts/selftest_native_runner.sh',
  'test/app_config_test.dart',
  'test/collection_screen_test.dart',
};

/// The marker each subsystem flag is supposed to write, and the file that
/// holds it. `store` is marked by the class it constructs, not by an import:
/// `package:carina/items.dart` carries `CarinaItem`, which the app's own item
/// model implements whether or not anything is persisted.
const _facetImport = {
  'monetization': ('lib/main.dart', 'package:carina/monetization.dart'),
  'guidance': ('lib/guidance_lessons.dart', 'package:carina/guidance.dart'),
  'catalog': ('lib/catalog_screen.dart', 'package:carina/catalog.dart'),
  'viewer': ('lib/viewer_screen.dart', 'package:carina/viewer.dart'),
  'store': ('lib/item_store.dart', 'SqfliteItemStore'),
  'debug_overlay': ('lib/main.dart', 'package:carina/debug.dart'),
};

void main() {
  test('default generation writes exactly the default tree', () async {
    final app = await renderBrick(['demo_app']);

    expect(filesIn(app).toSet(), _defaultTree);
  });

  test('a web-only app carries no part of the native rig', () async {
    final app = await renderBrick(['demo_app', '--platforms', 'web']);

    final rendered = filesIn(app);
    expect(rendered, isNot(contains(endsWith('.swift'))));
    expect(rendered, isNot(contains(endsWith('.kt'))));
    expect(rendered, isNot(contains('scripts/run_native_unit_tests.sh')));
    expect(rendered, isNot(contains('scripts/selftest_native_runner.sh')));
  });

  test('no rendered file carries an unsubstituted mustache tag', () async {
    for (final argv in [
      ['demo_app'],
      ['demo_app', '--all', '--integration-tests', '--platforms', 'ios,web'],
    ]) {
      final app = await renderBrick(argv);
      for (final relative in filesIn(app)) {
        expect(
          File('${app.path}/$relative').readAsStringSync(),
          isNot(contains('{{')),
          reason: '$relative in ${argv.join(' ')}',
        );
      }
    }
  });

  test('the generated app is born on the supported toolchain', () async {
    final app = await renderBrick(['demo_app']);

    expect(jsonDecode(File('${app.path}/.fvmrc').readAsStringSync()), {
      'flutter': SupportedToolchain.flutter,
    });
    final environment =
        (loadYaml(File('${app.path}/pubspec.yaml').readAsStringSync())
                as YamlMap)['environment']
            as YamlMap;
    expect(environment['sdk'], SupportedToolchain.dartSdk);
    expect(environment['flutter'], SupportedToolchain.flutterConstraint);
  });

  group('one subsystem at a time', () {
    for (final entry in _facetImport.entries) {
      final flag = entry.key.replaceAll('_', '-');
      test('--$flag wires only its own facet', () async {
        final app = await renderBrick(['demo_app', '--$flag']);
        final (host, marker) = entry.value;
        final sources = filesIn(app)
            .where((file) => file.endsWith('.dart'))
            .map((file) => File('${app.path}/$file').readAsStringSync())
            .join('\n');

        expect(File('${app.path}/$host').existsSync(), isTrue);
        expect(sources, contains(marker));
        for (final other in _facetImport.entries) {
          if (other.key == entry.key) continue;
          expect(
            sources,
            isNot(contains(other.value.$2)),
            reason: '${entry.key} must not pull in ${other.key}',
          );
        }
        expect(
          File('${app.path}/carina.yaml').readAsStringSync(),
          contains('${subsystemName(entry.key)}: true'),
        );
      });
    }
  });

  test('--all compiles every facet into one config', () async {
    final app = await renderBrick(['demo_app', '--all']);
    final main = File('${app.path}/lib/main.dart').readAsStringSync();
    final carinaYaml = File('${app.path}/carina.yaml').readAsStringSync();

    expect('services:'.allMatches(main).length, 1);
    for (final flag in _facetImport.keys) {
      expect(carinaYaml, contains('${subsystemName(flag)}: true'));
    }
    expect(carinaYaml, contains('collection: true'));
  });

  group('guidance renderer', () {
    test('inline note is the default', () async {
      final app = await renderBrick(['demo_app', '--guidance']);
      final lessons = File(
        '${app.path}/lib/guidance_lessons.dart',
      ).readAsStringSync();

      expect(lessons, contains('InlineNotePresenter'));
      expect(lessons, isNot(contains('SpotlightPresenter')));
    });

    test('spotlight replaces it', () async {
      final app = await renderBrick([
        'demo_app',
        '--guidance',
        '--guidance-renderer',
        'spotlight',
      ]);
      final lessons = File(
        '${app.path}/lib/guidance_lessons.dart',
      ).readAsStringSync();

      expect(lessons, contains('SpotlightPresenter'));
      expect(lessons, isNot(contains('InlineNotePresenter')));
    });

    test('neither renderer resurrects the onboarding subsystem', () async {
      for (final argv in [
        ['demo_app', '--guidance'],
        ['demo_app', '--guidance', '--guidance-renderer', 'spotlight'],
      ]) {
        final app = await renderBrick(argv);
        for (final relative in filesIn(app)) {
          expect(
            File('${app.path}/$relative').readAsStringSync().toLowerCase(),
            isNot(contains('onboarding')),
            reason: relative,
          );
        }
      }
    });
  });

  test('the store brings its own module, and only with --store', () async {
    expect(
      filesIn(await renderBrick(['demo_app', '--store'])),
      contains('lib/item_store.dart'),
    );
    expect(
      filesIn(await renderBrick(['demo_app'])),
      isNot(contains('lib/item_store.dart')),
    );
  });

  group('--monetization wires a store', () {
    // Regression: the template composed `Monetization.fromConfig` with no
    // `store:` and declared no adapter, so every generated selling app threw
    // an ArgumentError the moment `runCarina` read `appConfig`.
    test('from pub.dev by default', () async {
      final app = await renderBrick(['demo_app', '--monetization']);
      final pubspec =
          loadYaml(File('${app.path}/pubspec.yaml').readAsStringSync())
              as YamlMap;

      expect((pubspec['dependencies'] as YamlMap)['carina_iap'], '^0.1.0');
      expect(pubspec['dependency_overrides'], isNull);
      expect(
        File('${app.path}/lib/main.dart').readAsStringSync(),
        contains('store: InAppPurchaseStore()'),
      );
    });

    test('from the checkout, with carina overridden to match', () async {
      final app = await renderBrick([
        'demo_app',
        '--monetization',
        '--carina-path',
        '/checkout',
      ]);
      final pubspec =
          loadYaml(File('${app.path}/pubspec.yaml').readAsStringSync())
              as YamlMap;

      // carina_iap depends on carina from pub.dev; without the override the
      // app asks for carina from two sources and does not resolve at all.
      expect((pubspec['dependencies'] as YamlMap)['carina_iap'], {
        'path': '/checkout/carina_iap',
      });
      expect((pubspec['dependency_overrides'] as YamlMap)['carina'], {
        'path': '/checkout',
      });
    });

    test('and an app that sells nothing declares neither', () async {
      final app = await renderBrick(['demo_app', '--carina-path', '/checkout']);
      final pubspec = File('${app.path}/pubspec.yaml').readAsStringSync();

      expect(pubspec, isNot(contains('carina_iap')));
      expect(pubspec, isNot(contains('dependency_overrides')));
    });
  });

  test('the LICENSE carries the body the SPDX id names', () async {
    final bsd = await renderBrick(['demo_app']);
    final mit = await renderBrick(['demo_app', '--licence', 'MIT']);

    expect(
      File('${bsd.path}/LICENSE').readAsStringSync(),
      allOf(
        contains('Redistribution and use in source and binary forms'),
        isNot(contains('Permission is hereby granted')),
      ),
    );
    expect(
      File('${mit.path}/LICENSE').readAsStringSync(),
      allOf(
        contains('Permission is hereby granted'),
        isNot(contains('Neither the name of the copyright holder')),
      ),
    );
  });

  test('--integration-tests brings the whole rig', () async {
    final app = await renderBrick(['demo_app', '--integration-tests']);

    expect(
      filesIn(app),
      containsAll([
        'integration_test/all_tests.dart',
        'integration_test/collection_smoke_test.dart',
        'integration_test/fixtures/sample_item.json',
        'scripts/run_integration_tests.sh',
        'scripts/selftest_integration_runner.sh',
        'integration_test/store_assets_test.dart',
        'integration_test/store_assets/shots.json',
        'test_driver/store_assets_driver.dart',
      ]),
    );
    expect(
      File('${app.path}/pubspec.yaml').readAsStringSync(),
      contains('flavors:\n        - fixtures'),
    );
    expect(
      File('${app.path}/validators.conf').readAsStringSync(),
      contains('run_all_tests.sh --skip-integration'),
    );
    expect(
      File('${app.path}/pubspec.yaml').readAsStringSync(),
      allOf(contains('carina_shots: ^'), contains('flutter_driver:')),
      reason: 'the scaffolded capture entrypoints would not compile',
    );
  });

  test('a description with a colon still renders parseable YAML', () async {
    const description = 'Reference app: a garden, not a bookshelf.';
    final app = await renderBrick(['demo_app', '--description', description]);

    final pubspec =
        loadYaml(File('${app.path}/pubspec.yaml').readAsStringSync())
            as YamlMap;
    final carinaYaml =
        loadYaml(File('${app.path}/carina.yaml').readAsStringSync()) as YamlMap;

    expect(pubspec['description'], description);
    expect((carinaYaml['app'] as YamlMap)['description'], description);
  });

  group('the rendered carina.yaml declares its test-rig facets', () {
    Future<Object?> scriptsOf(List<String> argv) async {
      final app = await renderBrick(argv);
      final carinaYaml =
          loadYaml(File('${app.path}/carina.yaml').readAsStringSync())
              as YamlMap;
      return carinaYaml['scripts'];
    }

    test('a default render owns the runners and the native rig', () async {
      expect(await scriptsOf(['demo_app']), ['runners', 'native']);
    });

    test('--integration-tests adds the integration rig', () async {
      expect(await scriptsOf(['demo_app', '--integration-tests']), [
        'runners',
        'native',
        'integration',
      ]);
    });

    test('an app with no native project owns only the runners', () async {
      expect(await scriptsOf(['demo_app', '--platforms', 'web']), ['runners']);
    });
  });

  test('every declared brick variable is wired into a template', () {
    final declared = declaredBrickVariables();
    final templates = Directory(
      '${brickDirectory.path}/__brick__',
    ).listSync(recursive: true).whereType<File>();
    final body = [
      for (final file in templates) file.path,
      for (final file in templates) file.readAsStringSync(),
    ].join('\n');

    for (final variable in declared) {
      expect(body, contains(variable), reason: '$variable is declared, unused');
    }
  });
}
