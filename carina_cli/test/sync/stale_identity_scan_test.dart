import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/sync/identity_sync.dart';
import 'package:carina_cli/src/sync/stale_identity_scan.dart';
import 'package:carina_cli/src/sync/sync_report.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/render_brick.dart';
import '../helpers/sample_app.dart';

void main() {
  const scan = StaleIdentityScan();

  /// Writes the declared identity into the tree, so the scan sees only what
  /// sync could not fix.
  void sync(TargetApp app) =>
      IdentitySync(app, configOf(app)).run(staleCheck: false);

  List<StaleArtifact> scanAfterRename(TargetApp app) {
    renameToKomiro(app);
    sync(app);
    return scan.run(app, configOf(app));
  }

  group('StaleIdentityScan', () {
    test('reports exactly what the rename left behind', () {
      final app = copyAppTree();

      final artifacts = scanAfterRename(app);

      expect(artifacts.map((a) => '${a.kind.name} ${a.path}').toList()..sort(), [
        'leftoverToken ${p.join('.github', 'workflows', 'test.yml')}',
        'leftoverToken ${p.join('android', 'app', 'build.gradle.kts')}',
        // The macOS project still references fablum.app as the built
        // product and as the test host; the product name is Xcode's to
        // derive, so sync reports it rather than guessing its casing.
        'leftoverToken '
            '${p.join('macos', 'Runner.xcodeproj', 'project.pbxproj')}',
        'orphanFile ${p.join('android', 'fablum_android.iml')}',
        'orphanFile fablum.iml',
        'orphanSourceDir '
            '${p.join('android', 'app', 'src', 'main', 'kotlin', 'dev', 'madbunnies', 'fablum')}',
      ]);
    });

    test('names the Android host class the placeholder still points at', () {
      final app = copyAppTree();

      final gradle = scanAfterRename(
        app,
      ).singleWhere((a) => a.path.endsWith('build.gradle.kts'));

      expect(gradle.kind, StaleKind.leftoverToken);
      expect(
        gradle.detail,
        contains('dev.madbunnies.fablum.FablumCarApplication'),
      );
      expect(gradle.fix, isNotEmpty);
    });

    test('reports a previous name only when carina.yaml declares one', () {
      final app = copyAppTree();
      final workflow = p.join('.github', 'workflows', 'test.yml');

      final declared = scanAfterRename(app);
      expect(
        declared.singleWhere((a) => a.path == workflow).detail,
        contains('epist'),
      );

      editFile(
        app.carinaYaml,
        'previous_names: [fablum, epist]',
        'previous_names: []',
      );
      expect(
        scan.run(app, configOf(app)).map((a) => a.path),
        isNot(contains(workflow)),
      );
    });

    test('changes nothing it reports', () {
      final app = copyAppTree();

      final artifacts = scanAfterRename(app);

      for (final artifact in artifacts) {
        expect(
          FileSystemEntity.typeSync(p.join(app.root, artifact.path)),
          isNot(FileSystemEntityType.notFound),
          reason: artifact.path,
        );
      }
    });

    test('returns empty on a tree whose identity is consistent', () {
      final app = copyAppTree();
      sync(app);
      File(p.join(app.root, 'fablum.iml')).deleteSync();
      File(p.join(app.root, 'android', 'fablum_android.iml')).deleteSync();
      editFile(
        p.join(app.root, '.github', 'workflows', 'test.yml'),
        'flags: epist',
        'flags: fablum',
      );

      expect(
        File(app.androidGradle).readAsStringSync(),
        contains('dev.madbunnies.fablum'),
      );
      expect(scan.run(app, configOf(app)), isEmpty);
    });

    test('leaves a scheme named for a flavor the project declares', () {
      final app = copyAppTree();

      final artifacts = scanAfterRename(app);

      expect(
        File(app.iosPbxproj).readAsStringSync(),
        contains('name = "Debug-prod"'),
        reason:
            'the fixture must declare the flavors the schemes are named '
            'for, or the case proves nothing',
      );
      expect(
        artifacts.map((a) => a.path),
        isNot(contains(contains('.xcscheme'))),
      );
    });

    test('reports a scheme named for an app the project is not', () {
      final app = copyAppTree();
      final schemes = p.join(
        'ios',
        'Runner.xcodeproj',
        'xcshareddata',
        'xcschemes',
      );
      // The donor's own bytes under the donor's name: the scheme is a
      // leftover because of what it is called, not what it contains.
      File(
        p.join(app.root, schemes, 'prod.xcscheme'),
      ).copySync(p.join(app.root, schemes, 'fablum.xcscheme'));

      final artifacts = scanAfterRename(app);

      final leftover = artifacts.singleWhere(
        (a) => a.path == p.join(schemes, 'fablum.xcscheme'),
      );
      expect(leftover.kind, StaleKind.orphanFile);
      expect(leftover.detail, contains('fablum'));
    });

    test('says a Kotlin directory holds no package when it holds none', () {
      final app = copyAppTree();
      final kotlin = p.join(
        app.root,
        'android',
        'app',
        'src',
        'test',
        'kotlin',
      );
      Directory(kotlin).createSync(recursive: true);
      File(
        p.join(kotlin, 'MainActivityTest.kt'),
      ).writeAsStringSync('class MainActivityTest {}\n');

      final flat = scan
          .run(app, configOf(app))
          .singleWhere(
            (a) => a.path == p.join('android', 'app', 'src', 'test', 'kotlin'),
          );

      expect(flat.kind, StaleKind.orphanSourceDir);
      expect(flat.detail, contains('holds no package'));
      expect(flat.detail, contains('dev.madbunnies.fablum'));
    });

    test('brick output has no orphan Kotlin source directory', () async {
      final rendered = await renderBrick(['demo_app', '--all']);
      final app = TargetApp.at(rendered.path);

      expect(
        scan
            .run(app, configOf(app))
            .where((a) => a.kind == StaleKind.orphanSourceDir),
        isEmpty,
      );
    });
  });
}
