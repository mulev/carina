import 'dart:io';

import 'package:carina_cli/src/doctor/declared_flavors.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  test('the Android module declares its product flavors', () {
    expect(declaredFlavors(copyAppTree(), 'android'), {'prod', 'fixtures'});
  });

  test('the Xcode project declares its flavors', () {
    expect(declaredFlavors(copyAppTree(), 'ios'), {'prod', 'fixtures'});
  });

  test('a flavorless app declares none', () {
    final root = Directory.systemTemp.createTempSync('carina_flavorless_');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/android/app/build.gradle.kts')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
android {
    namespace = "dev.example.demo"

    signingConfigs {
        create("release") {
            keyAlias = "upload"
        }
    }
}
''');

    expect(declaredFlavors(TargetApp.at(root.path), 'android'), isEmpty);
  });

  test('an app with no native project at all declares none', () {
    final root = Directory.systemTemp.createTempSync('carina_no_platform_');
    addTearDown(() => root.deleteSync(recursive: true));

    final app = TargetApp.at(root.path);

    expect(declaredFlavors(app, 'android'), isEmpty);
    expect(declaredFlavors(app, 'ios'), isEmpty);
    expect(declaredFlavors(app, 'macos'), isEmpty);
  });
}
