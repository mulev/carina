import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('TargetApp', () {
    final app = TargetApp.at(p.join('home', 'dev', 'fablum'));

    test('joins every path from the root it was given', () {
      expect(app.carinaYaml, p.join(app.root, 'carina.yaml'));
      expect(app.pubspec, p.join(app.root, 'pubspec.yaml'));
      expect(app.fvmrc, p.join(app.root, '.fvmrc'));
      expect(app.libDir, p.join(app.root, 'lib'));
      expect(app.generatedConfig, p.join(app.root, 'lib', 'carina.g.dart'));
      expect(
        app.androidGradle,
        p.join(app.root, 'android', 'app', 'build.gradle.kts'),
      );
      expect(
        app.androidManifest,
        p.join(
          app.root,
          'android',
          'app',
          'src',
          'main',
          'AndroidManifest.xml',
        ),
      );
      expect(app.iosInfoPlist, p.join(app.root, 'ios', 'Runner', 'Info.plist'));
      expect(
        app.iosPbxproj,
        p.join(app.root, 'ios', 'Runner.xcodeproj', 'project.pbxproj'),
      );
    });

    test('names the platform directories the doctor requires', () {
      expect(app.platformDir('android'), p.join(app.root, 'android'));
      expect(app.platformDir('ios'), p.join(app.root, 'ios'));
    });

    test('joins the paths the sync writers rewrite', () {
      expect(
        app.macosAppInfoXcconfig,
        p.join(app.root, 'macos', 'Runner', 'Configs', 'AppInfo.xcconfig'),
      );
      expect(
        app.macosPbxproj,
        p.join(app.root, 'macos', 'Runner.xcodeproj', 'project.pbxproj'),
      );
      expect(app.windowsCmake, p.join(app.root, 'windows', 'CMakeLists.txt'));
      expect(
        app.windowsResource,
        p.join(app.root, 'windows', 'runner', 'Runner.rc'),
      );
      expect(
        app.windowsMain,
        p.join(app.root, 'windows', 'runner', 'main.cpp'),
      );
      expect(app.linuxCmake, p.join(app.root, 'linux', 'CMakeLists.txt'));
      expect(
        app.linuxApplication,
        p.join(app.root, 'linux', 'runner', 'my_application.cc'),
      );
      expect(app.webIndex, p.join(app.root, 'web', 'index.html'));
      expect(app.webManifest, p.join(app.root, 'web', 'manifest.json'));
    });

    test('resolves a path whose platform directory is absent', () {
      final absent = TargetApp.at(p.join('home', 'dev', 'no_such_app'));

      expect(absent.linuxCmake, p.join(absent.root, 'linux', 'CMakeLists.txt'));
      expect(absent.iosLprojDirs, isEmpty);
    });

    test('joins the locale paths under a root that does not exist', () {
      final absent = TargetApp.at(p.join('home', 'dev', 'no_such_app'));

      expect(absent.l10nYaml, p.join(absent.root, 'l10n.yaml'));
      expect(absent.carinaL10nYaml, p.join(absent.root, 'carina_l10n.yaml'));
      expect(absent.iosRunnerDir, p.join(absent.root, 'ios', 'Runner'));
    });

    test('lists every .lproj directory the iOS runner has', () {
      final tree = copyAppTree();

      expect(
        tree.iosLprojDirs.map((d) => p.basename(d.path)).toList()..sort(),
        ['ar.lproj', 'de.lproj', 'fr.lproj', 'ja.lproj'],
      );
      Directory(p.join(tree.root, 'ios', 'Runner')).deleteSync(recursive: true);
      expect(tree.iosLprojDirs, isEmpty);
    });

    test('lists every workflow the app has', () {
      final tree = copyAppTree();

      expect(tree.workflowFiles.map(p.basename).toList()..sort(), ['test.yml']);
      Directory(
        p.join(tree.root, '.github', 'workflows'),
      ).deleteSync(recursive: true);
      expect(tree.workflowFiles, isEmpty);
    });
  });
}
