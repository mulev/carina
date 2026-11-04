import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/doctor/toolchain_checks.dart';
import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('checkToolchain reads the pin', () {
    test('says nothing about a correctly pinned app', () {
      expect(checkToolchain(copyAppTree()), isEmpty);
    });

    test('reports an app that pins no Flutter version', () {
      final app = copyAppTree();
      File(app.fvmrc).deleteSync();

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('pins no Flutter version'));
      expect(findings.single.detail, contains('.fvmrc'));
    });

    test('reports an app pinned to another Flutter version', () {
      final app = copyAppTree();
      editFile(app.fvmrc, SupportedToolchain.flutter, '3.38.9');

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains(SupportedToolchain.flutter));
      expect(findings.single.detail, contains('3.38.9'));
    });

    test('reports an .fvmrc it cannot read instead of throwing', () {
      final app = copyAppTree();
      File(app.fvmrc).writeAsStringSync('not json');

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('(no flutter key)'));
    });
  });

  group('checkToolchain reads the pubspec environment', () {
    test('reports a Dart constraint carina does not support', () {
      final app = copyAppTree();
      editFile(app.pubspec, 'sdk: ^3.12.0', 'sdk: ^3.10.4');

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('pubspec.yaml'));
      expect(findings.single.detail, contains('^3.12.0'));
      expect(findings.single.detail, contains('^3.10.4'));
    });

    test('reports a Flutter floor that disagrees', () {
      final app = copyAppTree();
      editFile(
        app.pubspec,
        'flutter: "${SupportedToolchain.flutterConstraint}"',
        'flutter: ">=3.0.0"',
      );

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(
        findings.single.detail,
        contains(SupportedToolchain.flutterConstraint),
      );
      expect(findings.single.detail, contains('>=3.0.0'));
    });

    test('reports an app that declares no Flutter floor', () {
      final app = copyAppTree();
      editFile(
        app.pubspec,
        '\n  flutter: "${SupportedToolchain.flutterConstraint}"',
        '',
      );

      final findings = checkToolchain(app);

      // carina sync writes the key whether or not the app has one, so a
      // silent doctor here would mean "clean" on a tree sync still rewrites.
      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('(not declared)'));
      expect(
        findings.single.detail,
        contains(SupportedToolchain.flutterConstraint),
      );
    });

    test('leaves a missing pubspec to checkIdentity', () {
      final app = _pinnedEmptyApp();

      expect(checkToolchain(app), isEmpty);
    });
  });

  group('checkToolchain reads CI', () {
    test('reports a step that installs another Flutter version', () {
      final app = copyAppTree();
      _workflow(app, "          flutter-version: '3.24.0'");

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('.github/workflows/drift.yml:'));
      expect(findings.single.detail, contains('3.24.0'));
    });

    test('reports a step that installs whatever Flutter is newest', () {
      final app = copyAppTree();
      _workflow(app, '');

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('whatever Flutter is newest'));
      expect(findings.single.detail, contains('(no flutter-version)'));
    });

    test('says nothing about a step that reads the pin', () {
      final app = copyAppTree();
      _workflow(app, '          flutter-version-file: .fvmrc');

      expect(checkToolchain(app), isEmpty);
    });

    test('reports a step that reads a version file other than .fvmrc', () {
      final app = copyAppTree();
      _workflow(app, '          flutter-version-file: pubspec.yaml');

      final findings = checkToolchain(app);

      // sync rewrites this key, so accepting any value here would report
      // clean on a tree the next sync changes.
      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('drift.yml:'));
      expect(findings.single.detail, contains('pubspec.yaml'));
      expect(findings.single.detail, contains('.fvmrc'));
    });

    test('reports a .fvmrc step that still carries a channel', () {
      final app = copyAppTree();
      _workflow(
        app,
        '          flutter-version-file: .fvmrc\n'
        "          channel: 'stable'",
      );

      final findings = checkToolchain(app);

      // sync removes the channel from this step, so a silent doctor would
      // report clean on a tree the next sync changes.
      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('drift.yml:'));
      expect(findings.single.detail, contains('channel'));
    });

    test('reports a .fvmrc step that still carries a flutter-version', () {
      final app = copyAppTree();
      _workflow(
        app,
        '          flutter-version-file: .fvmrc\n'
        "          flutter-version: '3.24.0'",
      );

      final findings = checkToolchain(app);

      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('drift.yml:'));
      expect(findings.single.detail, contains('3.24.0'));
    });

    test('reads every workflow in the directory', () {
      final app = copyAppTree();
      _workflow(app, "          flutter-version: '3.24.0'");

      final findings = checkToolchain(app);

      expect(
        File(p.join(app.root, '.github', 'workflows', 'test.yml')).existsSync(),
        isTrue,
        reason: 'the correct workflow must be there beside the drifted one',
      );
      expect(findings, hasLength(1));
      expect(findings.single.detail, contains('drift.yml'));
    });

    test('leaves a workflow it cannot parse to the app', () {
      final app = copyAppTree();
      File(p.join(app.root, '.github', 'workflows', 'drift.yml'))
        ..createSync(recursive: true)
        ..writeAsStringSync(': : :');

      expect(checkToolchain(app), isEmpty);
    });
  });

  test('every finding names carina sync as the edit that resolves it', () {
    final app = copyAppTree();
    File(app.fvmrc).deleteSync();
    editFile(app.pubspec, 'sdk: ^3.12.0', 'sdk: ^3.10.4');
    _workflow(app, "          flutter-version: '3.24.0'");

    final findings = checkToolchain(app);

    expect(findings, hasLength(3));
    expect(findings.map((f) => f.fix).toSet(), {'carina sync'});
  });
}

/// An app root holding nothing but a correct `.fvmrc`.
TargetApp _pinnedEmptyApp() {
  final target = Directory.systemTemp.createTempSync('carina_cli_pinned_');
  addTearDown(() => target.deleteSync(recursive: true));
  File(
    p.join(target.path, '.fvmrc'),
  ).writeAsStringSync('{"flutter":"${SupportedToolchain.flutter}"}');
  return TargetApp.at(target.path);
}

/// Writes a one-job workflow into [app] whose flutter-action step carries
/// [inputs], the whole `with:` body at its own indentation.
void _workflow(TargetApp app, String inputs) =>
    File(p.join(app.root, '.github', 'workflows', 'drift.yml'))
      ..createSync(recursive: true)
      ..writeAsStringSync('''
name: Drift
on: [push]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: subosito/flutter-action@v2
        with:
${inputs.isEmpty ? '' : '$inputs\n'}''');
