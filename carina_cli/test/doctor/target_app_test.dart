import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('TargetApp', () {
    final app = TargetApp.at(p.join('home', 'dev', 'fablum'));

    test('joins every path from the root it was given', () {
      expect(app.carinaYaml, p.join(app.root, 'carina.yaml'));
      expect(app.pubspec, p.join(app.root, 'pubspec.yaml'));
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
  });
}
