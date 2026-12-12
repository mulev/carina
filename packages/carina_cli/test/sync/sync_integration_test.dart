import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

Map<String, String> _digests(TargetApp app) => {
  for (final entity in Directory(app.root).listSync(recursive: true))
    if (entity is File)
      p.relative(entity.path, from: app.root): sha256
          .convert(entity.readAsBytesSync())
          .toString(),
};

Map<String, DateTime> _stamps(TargetApp app) => {
  for (final entity in Directory(app.root).listSync(recursive: true))
    if (entity is File)
      p.relative(entity.path, from: app.root): entity.lastModifiedSync(),
};

String _read(TargetApp app, List<String> parts) =>
    File(p.join(app.root, p.joinAll(parts))).readAsStringSync();

void main() {
  group('carina sync over a renamed app', () {
    test(
      'propagates the declared identity into every native project',
      () async {
        final app = copyAppTree();
        renameToKomiro(app);

        final run = await runCarina(['sync', '--root', app.root]);
        expect(run.code, 0);

        expect(_read(app, ['pubspec.yaml']), contains('name: komiro'));
        expect(
          _read(app, ['pubspec.yaml']),
          contains('description: "Komiro - Epub, PDF & Audiobook Reader"'),
        );

        final iosPlist = _read(app, ['ios', 'Runner', 'Info.plist']);
        expect(iosPlist, contains('<string>Komiro</string>'));
        expect(iosPlist, contains('<string>komiro</string>'));
        final pbxproj = _read(app, [
          'ios',
          'Runner.xcodeproj',
          'project.pbxproj',
        ]);
        expect('dev.madbunnies.komiro'.allMatches(pbxproj), hasLength(27));
        expect(
          'dev.madbunnies.komiro.FablumIntents;'.allMatches(pbxproj),
          hasLength(9),
        );
        expect(
          'dev.madbunnies.komiro.RunnerTests;'.allMatches(pbxproj),
          hasLength(9),
        );
        expect(
          'INFOPLIST_KEY_CFBundleDisplayName = Komiro;'.allMatches(pbxproj),
          hasLength(9),
        );
        for (final locale in ['de', 'fr', 'ja', 'ar']) {
          expect(
            _read(app, ['ios', 'Runner', '$locale.lproj', 'InfoPlist.strings']),
            '"CFBundleDisplayName" = "Komiro";\n',
            reason: locale,
          );
        }

        final xcconfig = _read(app, [
          'macos',
          'Runner',
          'Configs',
          'AppInfo.xcconfig',
        ]);
        expect(xcconfig, contains('PRODUCT_NAME = Komiro'));
        expect(
          xcconfig,
          contains('PRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.komiro'),
        );
        expect(xcconfig, contains('Copyright © 2026 Mad Bunnies.'));
        expect(
          _read(app, ['macos', 'Runner.xcodeproj', 'project.pbxproj']),
          contains('dev.madbunnies.komiro.RunnerTests'),
        );

        expect(
          _read(app, ['android', 'app', 'src', 'main', 'AndroidManifest.xml']),
          contains('android:label="Komiro"'),
        );
        final gradle = _read(app, ['android', 'app', 'build.gradle.kts']);
        expect(gradle, contains('namespace = "dev.madbunnies.komiro"'));
        expect(gradle, contains('applicationId = "dev.madbunnies.komiro"'));

        final windowsCmake = _read(app, ['windows', 'CMakeLists.txt']);
        expect(windowsCmake, contains('project(komiro LANGUAGES CXX)'));
        expect(windowsCmake, contains('set(BINARY_NAME "komiro")'));
        final resource = _read(app, ['windows', 'runner', 'Runner.rc']);
        expect(resource, contains('VALUE "CompanyName", "Mad Bunnies"'));
        expect(resource, contains('VALUE "ProductName", "Komiro"'));
        expect(
          _read(app, ['windows', 'runner', 'main.cpp']),
          contains('window.Create(L"Komiro"'),
        );

        final linuxCmake = _read(app, ['linux', 'CMakeLists.txt']);
        expect(linuxCmake, contains('set(BINARY_NAME "komiro")'));
        expect(
          linuxCmake,
          contains('set(APPLICATION_ID "dev.madbunnies.komiro")'),
        );
        expect(
          _read(app, ['linux', 'runner', 'my_application.cc']),
          isNot(contains('epist')),
        );

        expect(
          _read(app, ['web', 'index.html']),
          contains('<title>Komiro</title>'),
        );
        expect(
          _read(app, ['web', 'manifest.json']),
          contains('"name": "Komiro"'),
        );
      },
    );

    test('run 2 changes nothing run 1 did not already change', () async {
      final app = copyAppTree();
      renameToKomiro(app);
      final pristine = _digests(app);

      await runCarina(['sync', '--root', app.root]);
      final afterFirst = _digests(app);

      final second = await runCarina(['sync', '--root', app.root]);

      expect(
        afterFirst,
        isNot(pristine),
        reason: 'run 1 must change the tree, or idempotency proves nothing',
      );
      expect(_digests(app), afterFirst);
      expect(second.code, 0);
      expect(second.out, contains('already in sync'));
    });

    test('a tree already in sync is not reopened for writing', () async {
      final app = copyAppTree();
      renameToKomiro(app);
      await runCarina(['sync', '--root', app.root]);
      final stamps = _stamps(app);

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 0);
      expect(run.out, contains('already in sync'));
      expect(_stamps(app), stamps);
    });

    test(
      'skips an undeclared platform and fails a missing declared one',
      () async {
        final app = copyAppTree();
        renameToKomiro(app);
        Directory(app.platformDir('linux')).deleteSync(recursive: true);
        editFile(
          app.carinaYaml,
          'platforms: [ios, android, macos, windows, linux, web]',
          'platforms: [ios, android, macos, windows, web]',
        );

        final skipped = await runCarina(['sync', '--root', app.root]);
        expect(skipped.code, 0);
        expect(skipped.out, contains('skipped, not in platforms: linux'));

        editFile(
          app.carinaYaml,
          'platforms: [ios, android, macos, windows, web]',
          'platforms: [ios, android, macos, windows, linux, web]',
        );
        final missing = await runCarina(['sync', '--root', app.root]);

        expect(missing.code, 1);
        expect(missing.out, contains(app.platformDir('linux')));
      },
    );

    test('reports the leftovers it cannot fix, and deletes none', () async {
      final app = copyAppTree();
      renameToKomiro(app);

      final run = await runCarina(['sync', '--root', app.root]);

      expect(run.code, 0);
      final stale = run.out.substring(
        run.out.indexOf('stale, sync reports these'),
      );
      expect(stale, contains('fablum.iml'));
      expect(stale, contains(p.join('android', 'fablum_android.iml')));
      expect(
        stale,
        contains(
          p.join(
            'android',
            'app',
            'src',
            'main',
            'kotlin',
            'dev',
            'madbunnies',
            'fablum',
          ),
        ),
      );
      expect(stale, contains('FablumCarApplication'));
      expect(stale, contains(p.join('.github', 'workflows', 'test.yml')));
      expect(
        stale,
        contains(p.join('macos', 'Runner.xcodeproj', 'project.pbxproj')),
      );
      expect(stale, isNot(contains('my_application.cc')));

      expect(File(p.join(app.root, 'fablum.iml')).existsSync(), isTrue);
      expect(
        File(p.join(app.root, 'android', 'fablum_android.iml')).existsSync(),
        isTrue,
      );
      expect(
        Directory(
          p.join(
            app.root,
            'android',
            'app',
            'src',
            'main',
            'kotlin',
            'dev',
            'madbunnies',
            'fablum',
          ),
        ).existsSync(),
        isTrue,
      );
    });
  });
}
