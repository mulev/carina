import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../helpers/render_brick.dart';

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
        'path': '/checkout/packages/carina_iap',
      });
      expect((pubspec['dependency_overrides'] as YamlMap)['carina'], {
        'path': '/checkout/packages/carina',
      });
    });

    test('and an app that sells nothing declares neither', () async {
      final app = await renderBrick(['demo_app', '--carina-path', '/checkout']);
      final pubspec = File('${app.path}/pubspec.yaml').readAsStringSync();

      expect(pubspec, isNot(contains('carina_iap')));
      expect(pubspec, isNot(contains('dependency_overrides')));
    });
  });
}
