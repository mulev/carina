import 'package:args/args.dart';
import 'package:carina_cli/src/new/app_variables.dart';
import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:test/test.dart';

AppVariables _vars(List<String> argv) {
  final parser = ArgParser();
  declareAppOptions(parser);
  return AppVariables.fromArgs(parser.parse(argv));
}

Map<String, Object?> _map(List<String> argv) => _vars(argv).toMap();

void main() {
  group('app name', () {
    test('accepts a Dart package name', () {
      expect(_map(['my_app'])['app_name'], 'my_app');
    });

    for (final name in ['My-App', '1app', 'my app', 'class']) {
      test('rejects "$name"', () {
        expect(
          () => _vars([name]),
          throwsA(isA<InvalidAppInput>()),
          reason: '$name is not a usable package name',
        );
      });
    }

    test('rejects a missing name', () {
      expect(() => _vars([]), throwsA(isA<InvalidAppInput>()));
    });
  });

  group('identity', () {
    test('an org without a dot is rejected', () {
      expect(
        () => _vars(['my_app', '--org', 'acme']),
        throwsA(isA<InvalidAppInput>()),
      );
    });

    test('derives both ids from the org', () {
      final vars = _map(['my_app', '--org', 'com.acme']);

      expect(vars['bundle_id'], 'com.acme.myapp');
      expect(vars['application_id'], 'com.acme.my_app');
      expect(vars['application_id_path'], 'com/acme/my_app');
      expect(vars['channel_prefix'], 'com.acme.my_app');
      expect(vars['organization'], 'Acme');
      expect(vars['copyright_holder'], 'Acme');
    });

    test('defaults fill the identity carina.yaml requires', () {
      final vars = _map(['my_app']);

      expect(vars['display_name'], 'My App');
      expect(vars['description'], 'A carina app.');
      expect(vars['user_agent'], 'My App/0.1.0');
      expect(vars['support_email'], 'support@example.com');
      expect(vars['homepage'], 'https://example.com');
      expect(vars['item_label'], 'Item');
      expect(vars['item_noun'], 'item');
      expect(vars['item_noun_plural'], 'items');
      expect(vars['copyright_year'], DateTime.now().year);
    });

    test('a repository becomes the homepage', () {
      final vars = _map([
        'my_app',
        '--repository',
        'https://github.com/example/my_app',
      ]);

      expect(vars['repository'], 'https://github.com/example/my_app');
      expect(vars['homepage'], 'https://github.com/example/my_app');
    });

    test('a description with a colon is kept verbatim', () {
      final vars = _map(['my_app', '--description', 'A garden: not a shelf.']);

      expect(vars['description'], 'A garden: not a shelf.');
    });

    for (final bad in ['A "quoted" app.', r'A back\slash app.']) {
      test('rejects the description $bad', () {
        expect(
          () => _vars(['my_app', '--description', bad]),
          throwsA(isA<InvalidAppInput>()),
          reason: 'the generated YAML double-quotes the description',
        );
      });
    }
  });

  group('platforms', () {
    test('defaults to ios and android', () {
      final vars = _map(['my_app']);

      expect(vars['platform_ios'], isTrue);
      expect(vars['platform_android'], isTrue);
      expect(vars['platform_macos'], isFalse);
      expect(_vars(['my_app']).platformFlag, 'ios,android');
    });

    test('a named set turns the others off', () {
      final vars = _map(['my_app', '--platforms', 'ios,web']);

      expect(vars['platform_ios'], isTrue);
      expect(vars['platform_web'], isTrue);
      for (final off in ['android', 'macos', 'windows', 'linux']) {
        expect(vars['platform_$off'], isFalse, reason: off);
      }
    });

    test('an unknown platform is rejected', () {
      expect(
        () => _vars(['my_app', '--platforms', 'ios,toaster']),
        throwsA(isA<InvalidAppInput>()),
      );
    });
  });

  group('native tests', () {
    for (final platforms in ['ios', 'android', 'ios,android']) {
      test('$platforms has a native project worth unit testing', () {
        expect(
          _map(['my_app', '--platforms', platforms])['native_tests'],
          isTrue,
        );
      });
    }

    test('the default platform set is native', () {
      expect(_map(['my_app'])['native_tests'], isTrue);
    });

    test('a web-only app has none', () {
      expect(_map(['my_app', '--platforms', 'web'])['native_tests'], isFalse);
    });

    test('a desktop-only app has none', () {
      expect(
        _map(['my_app', '--platforms', 'macos,windows,linux'])['native_tests'],
        isFalse,
      );
    });
  });

  group('licence', () {
    test('BSD-3-Clause is the default', () {
      final vars = _map(['my_app']);

      expect(vars['licence'], 'BSD-3-Clause');
      expect(vars['licence_mit'], isFalse);
    });

    test('MIT switches the body the template renders', () {
      final vars = _map(['my_app', '--licence', 'MIT']);

      expect(vars['licence'], 'MIT');
      expect(vars['licence_mit'], isTrue);
    });

    test('an unsupported id names the supported set', () {
      expect(
        () => _vars(['my_app', '--licence', 'LGPL-3.0']),
        throwsA(
          isA<InvalidAppInput>().having(
            (e) => e.message,
            'message',
            allOf(contains('BSD-3-Clause'), contains('MIT')),
          ),
        ),
      );
    });
  });

  group('subsystems', () {
    test('none are on by default', () {
      final vars = _map(['my_app']);

      for (final flag in [
        'monetization',
        'guidance',
        'guidance_spotlight',
        'catalog',
        'viewer',
        'store',
        'debug_overlay',
        'integration_tests',
      ]) {
        expect(vars[flag], isFalse, reason: flag);
      }
    });

    test('--all turns the six on and leaves the test rig off', () {
      final vars = _map(['my_app', '--all']);

      for (final flag in [
        'monetization',
        'guidance',
        'catalog',
        'viewer',
        'store',
        'debug_overlay',
      ]) {
        expect(vars[flag], isTrue, reason: flag);
      }
      expect(vars['integration_tests'], isFalse);
    });

    test('spotlight is a guidance choice', () {
      expect(
        _map([
          'my_app',
          '--guidance',
          '--guidance-renderer',
          'spotlight',
        ])['guidance_spotlight'],
        isTrue,
      );
      expect(_map(['my_app', '--guidance'])['guidance_spotlight'], isFalse);
      expect(
        () => _vars(['my_app', '--guidance-renderer', 'spotlight']),
        throwsA(isA<InvalidAppInput>()),
      );
    });
  });

  group('carina dependency', () {
    test('defaults to the published constraint', () {
      expect(_map(['my_app'])['carina_dependency'], startsWith('^'));
    });

    test('--carina-path depends on the checkout\'s packages/carina', () {
      expect(
        _map(['my_app', '--carina-path', '../..'])['carina_dependency'],
        '\n    path: ../../packages/carina',
      );
    });

    test('--carina-path takes the rig from the same checkout', () {
      expect(
        _map(['my_app', '--carina-path', '../..'])['carina_shots_dependency'],
        '\n    path: ../../packages/carina_shots',
      );
    });

    test('--carina-path takes the store adapter from the same checkout', () {
      expect(
        _map(['my_app', '--carina-path', '../..'])['carina_iap_dependency'],
        '\n    path: ../../packages/carina_iap',
      );
    });
  });

  test('the toolchain variables come from the constant, never typed', () {
    final map = _map(['my_app']);

    expect(map['flutter_version'], SupportedToolchain.flutter);
    expect(map['dart_sdk_constraint'], SupportedToolchain.dartSdk);
    expect(map['flutter_constraint'], SupportedToolchain.flutterConstraint);
  });
}
