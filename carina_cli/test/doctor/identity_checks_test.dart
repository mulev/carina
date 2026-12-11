import 'dart:io';

import 'package:carina_cli/src/doctor/identity_checks.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

CarinaYaml _yamlOf(TargetApp app) => CarinaYaml.parse(
  File(app.carinaYaml).readAsStringSync(),
  path: app.carinaYaml,
);

void main() {
  group('checkIdentity', () {
    test('reports nothing on an app that agrees with carina.yaml', () {
      final app = copySampleApp();

      expect(checkIdentity(_yamlOf(app), app), isEmpty);
    });

    test('reports a pubspec name that drifted', () {
      final app = copySampleApp();
      editFile(app.pubspec, 'name: fablum', 'name: fablum_beta');

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('pubspec.yaml'));
      expect(findings.single.detail, contains('fablum_beta'));
    });

    test('reports a pubspec version that drifted', () {
      final app = copySampleApp();
      editFile(app.pubspec, 'version: 3.1.0', 'version: 3.0.9');

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('3.0.9'));
    });

    test('says nothing about a build number carina.yaml never declared', () {
      // Regression: a release job bumps `+N` on every push. Reporting it as
      // drift sends the reader to `carina sync`, which used to undo it.
      final app = copySampleApp();
      editFile(app.pubspec, 'version: 3.1.0', 'version: 3.1.0+41');

      expect(checkIdentity(_yamlOf(app), app), isEmpty);
    });

    test('still reports drift under a build number', () {
      final app = copySampleApp();
      editFile(app.pubspec, 'version: 3.1.0', 'version: 3.0.9+41');

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('3.0.9'));
    });

    test('reports a mutated applicationId, naming the gradle file', () {
      final app = copySampleApp();
      editFile(
        app.androidGradle,
        'applicationId = "dev.madbunnies.fablum"',
        'applicationId = "dev.madbunnies.fablum.beta"',
      );

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('build.gradle.kts'));
      expect(findings.single.fix, 'carina sync');
    });

    test('reports a mutated namespace', () {
      final app = copySampleApp();
      editFile(
        app.androidGradle,
        'namespace = "dev.madbunnies.fablum"',
        'namespace = "dev.madbunnies.old"',
      );

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('dev.madbunnies.old'));
    });

    test('reports a mutated android:label', () {
      final app = copySampleApp();
      editFile(
        app.androidManifest,
        'android:label="Fablum"',
        'android:label="Fablum Beta"',
      );

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('AndroidManifest.xml'));
    });

    test('reports a mutated Runner bundle id, ignoring extension targets', () {
      final app = copySampleApp();
      editFile(
        app.iosPbxproj,
        'PRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.fablum;',
        'PRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.fablum.beta;',
      );

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('project.pbxproj'));
    });

    test('accepts the .FablumIntents and .RunnerTests identifiers', () {
      final app = copySampleApp();

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, isEmpty);
      expect(
        File(app.iosPbxproj).readAsStringSync(),
        allOf(contains('.FablumIntents;'), contains('.RunnerTests;')),
      );
    });

    test('reports a mutated CFBundleDisplayName', () {
      final app = copySampleApp();
      editFile(
        app.iosInfoPlist,
        '<string>Fablum</string>',
        '<string>Fablum Beta</string>',
      );

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('Info.plist'));
    });

    test('skips a platform the app does not declare', () {
      final app = copySampleApp();
      editFile(app.carinaYaml, 'platforms: [ios, android]', 'platforms: []');
      Directory(app.platformDir('ios')).deleteSync(recursive: true);
      Directory(app.platformDir('android')).deleteSync(recursive: true);

      expect(checkIdentity(_yamlOf(app), app), isEmpty);
    });

    test('reports a declared platform whose directory is missing', () {
      final app = copySampleApp();
      Directory(app.platformDir('ios')).deleteSync(recursive: true);

      final findings = checkIdentity(_yamlOf(app), app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('ios'));
    });
  });
}
