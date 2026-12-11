import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../helpers/render_brick.dart';
import '../helpers/sample_app.dart' show carinaRoot;

/// Every file a default `carina new` renders. The two native test sources are
/// platform-gated and present because `--platforms` defaults to `ios,android`.
const _defaultTree = {
  '.envrc',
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
  'android/app/src/test/kotlin/com/example/demo_app/MainActivityTest.kt',
  'ios/RunnerTests/RunnerTests.swift',
  'lib/collection_screen.dart',
  'lib/item.dart',
  'lib/l10n/app_en.arb',
  'lib/main.dart',
  'scripts/build_number.sh',
  'test/app_config_test.dart',
  'test/collection_screen_test.dart',
};

void main() {
  test('default generation writes exactly the default tree', () async {
    final app = await renderBrick(['demo_app']);

    expect(filesIn(app).toSet(), _defaultTree);
  });

  test('the generated .envrc is the one every repo here carries', () async {
    final app = await renderBrick(['demo_app']);

    expect(
      File('${app.path}/.envrc').readAsStringSync(),
      File(p.join(carinaRoot, '.envrc')).readAsStringSync(),
      reason:
          'a generated app puts the pinned SDK on PATH the same way carina '
          'itself does, or direnv resolves a different flutter there',
    );
  });

  test('the Kotlin unit test declares the package it sits in', () async {
    final app = await renderBrick(['demo_app']);

    expect(
      File(
        '${app.path}/android/app/src/test/kotlin/com/example/demo_app'
        '/MainActivityTest.kt',
      ).readAsLinesSync().first,
      'package com.example.demo_app',
    );
  });

  test('a web-only app carries no part of the native rig', () async {
    final app = await renderBrick(['demo_app', '--platforms', 'web']);

    final rendered = filesIn(app);
    expect(rendered, isNot(contains(endsWith('.swift'))));
    expect(rendered, isNot(contains(endsWith('.kt'))));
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

  test(
    'the generated entrypoint reads its identity from carina.g.dart',
    () async {
      // --monetization so the product-id literal is rendered: it is a store
      // listing identifier carina.yaml does not declare, so the literal check
      // below is scoped to the config rather than the file.
      final app = await renderBrick(['demo_app', '--monetization']);
      final source = File('${app.path}/lib/main.dart').readAsStringSync();
      final config = source.substring(
        source.indexOf('final CarinaConfig appConfig'),
      );

      expect(source, contains("import 'carina.g.dart';"));
      expect(config, contains('appId: carinaAppId'));
      expect(config, contains('appName: carinaAppName'));
      expect(config, contains('shakeChannelName: carinaShakeChannel'));
      expect(
        config,
        isNot(contains("appId: '")),
        reason: 'the identity would come from a second copy, not carina.yaml',
      );
      expect(
        source,
        contains('HttpService.configure(userAgent: carinaUserAgent)'),
      );
    },
  );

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
      contains('carina test all --skip-integration'),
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

    test('--integration-tests changes no facet', () async {
      expect(await scriptsOf(['demo_app', '--integration-tests']), [
        'runners',
        'native',
      ]);
    });

    test('--integration-tests declares the flavor its suites build', () async {
      final app = await renderBrick(['demo_app', '--integration-tests']);
      final rendered =
          loadYaml(File('${app.path}/carina.yaml').readAsStringSync())
              as YamlMap;

      expect(rendered['tests'], {
        'flavor': 'fixtures',
        'gradle_unit_task': ':app:testProdDebugUnitTest',
      });
      expect(rendered['run'], {'flavor': 'prod'});

      final flavorless = await renderBrick(['demo_app']);
      final defaults =
          loadYaml(File('${flavorless.path}/carina.yaml').readAsStringSync())
              as YamlMap;

      expect(defaults.containsKey('tests'), isFalse);
      expect(defaults.containsKey('run'), isFalse);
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
