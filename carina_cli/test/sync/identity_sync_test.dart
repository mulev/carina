import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/sync/identity_sync.dart';
import 'package:carina_cli/src/sync/stale_identity_scan.dart';
import 'package:carina_cli/src/sync/sync_report.dart';
import 'package:carina_cli/src/sync/sync_target.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

class _FakeTarget implements SyncTarget {
  _FakeTarget(this.id, this.calls, {this.present = true, this.changes});

  @override
  final String id;

  final List<String> calls;
  final bool present;
  final List<SyncChange>? changes;

  @override
  bool isPresent(TargetApp app) => present;

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    calls.add(id);
    return changes ?? const [];
  }
}

class _ExplodingScan implements StaleIdentityScan {
  @override
  List<StaleArtifact> run(TargetApp app, CarinaYaml config) =>
      throw StateError('the scan walked the tree');
}

void main() {
  group('IdentitySync', () {
    test('runs the pubspec writer first, then the declared platforms', () {
      final app = copyAppTree();
      final calls = <String>[];

      final report = IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget('pubspec', calls),
        toolchainTarget: _FakeTarget('toolchain', calls),
        platformTargets: [
          _FakeTarget('ios', calls),
          _FakeTarget('android', calls),
          _FakeTarget('web', calls),
        ],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(calls, ['pubspec', 'toolchain', 'ios', 'android', 'web']);
      expect(report.skipped, isEmpty);
    });

    test('skips and names a platform that carina.yaml does not declare', () {
      final app = copyAppTree();
      editFile(
        app.carinaYaml,
        'platforms: [ios, android, macos, windows, linux, web]',
        'platforms: [ios]',
      );
      final calls = <String>[];

      final report = IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget('pubspec', calls),
        platformTargets: [
          _FakeTarget('ios', calls),
          _FakeTarget('linux', calls),
        ],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(calls, ['pubspec', 'ios']);
      expect(report.skipped, ['linux']);
      expect(report.render(), contains('skipped, not in platforms: linux'));
    });

    test('throws when a declared platform is missing on disk', () {
      final app = copyAppTree();
      final calls = <String>[];

      expect(
        () => IdentitySync(
          app,
          configOf(app),
          pubspecTarget: _FakeTarget('pubspec', calls),
          platformTargets: [_FakeTarget('linux', calls, present: false)],
          scan: _ExplodingScan(),
        ).run(staleCheck: false),
        throwsA(
          isA<MissingPlatformException>().having(
            (e) => e.toString(),
            'message',
            allOf(contains('linux'), contains(app.root)),
          ),
        ),
      );
    });

    test('syncs the pubspec even when no platform is declared', () {
      final app = copyAppTree();
      editFile(
        app.carinaYaml,
        'platforms: [ios, android, macos, windows, linux, web]',
        'platforms: []',
      );
      final calls = <String>[];

      IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget('pubspec', calls),
        toolchainTarget: _FakeTarget('toolchain', calls),
        platformTargets: [_FakeTarget('ios', calls)],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(calls, ['pubspec', 'toolchain']);
    });

    test('applies the test rig ungated, after the pubspec', () {
      final app = copyAppTree();
      editFile(
        app.carinaYaml,
        'platforms: [ios, android, macos, windows, linux, web]',
        'platforms: []',
      );
      final calls = <String>[];

      IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget('pubspec', calls),
        toolchainTarget: _FakeTarget('toolchain', calls),
        testRigTarget: _FakeTarget('scripts', calls),
        platformTargets: [_FakeTarget('ios', calls)],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(calls, ['pubspec', 'toolchain', 'scripts']);
    });

    test('leaves an executable change runnable', () {
      final app = copyAppTree();
      final path = p.join(app.root, 'validate');

      IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget(
          'pubspec',
          [],
          changes: [
            SyncChange.write(
              path,
              before: '',
              after: '#!/bin/sh\nexit 0\n',
              summary: 'missing',
              executable: true,
            ),
          ],
        ),
        platformTargets: const [],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(File(path).statSync().modeString(), contains('x'));
    });

    test('leaves a change that is not executable alone', () {
      final app = copyAppTree();
      final path = p.join(app.root, 'validators.conf');

      IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget(
          'pubspec',
          [],
          changes: [
            SyncChange.write(
              path,
              before: '',
              after: 'phase-exit | static | true\n',
              summary: 'missing',
            ),
          ],
        ),
        platformTargets: const [],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(File(path).statSync().modeString(), isNot(contains('x')));
    });

    test('a dry run reports every change and writes none', () {
      final app = copyAppTree();
      final path = p.join(app.root, 'pubspec.yaml');
      final before = File(path).readAsStringSync();

      final report = IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget(
          'pubspec',
          [],
          changes: [
            SyncChange.write(
              path,
              before: before,
              after: 'name: komiro\n',
              summary: 'name',
            ),
          ],
        ),
        platformTargets: const [],
        scan: _ExplodingScan(),
      ).run(dryRun: true, staleCheck: false);

      expect(report.changes, hasLength(1));
      expect(report.wroteAnything, isTrue);
      expect(report.exitCode, 1);
      expect(File(path).readAsStringSync(), before);
    });

    test('writes a change whose bytes differ', () {
      final app = copyAppTree();
      final path = p.join(app.root, 'pubspec.yaml');

      IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget(
          'pubspec',
          [],
          changes: [
            SyncChange.write(
              path,
              before: File(path).readAsStringSync(),
              after: 'name: komiro\n',
              summary: 'name',
            ),
          ],
        ),
        platformTargets: const [],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(File(path).readAsStringSync(), 'name: komiro\n');
    });

    test('never writes a change whose before and after are equal', () {
      final app = copyAppTree();
      final path = p.join(app.root, 'never_written.txt');

      final report = IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget(
          'pubspec',
          [],
          changes: [
            SyncChange.write(
              path,
              before: 'same',
              after: 'same',
              summary: 'nothing',
            ),
          ],
        ),
        platformTargets: const [],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(File(path).existsSync(), isFalse);
      expect(report.wroteAnything, isFalse);
    });

    test('staleCheck false returns no artifacts and never walks the tree', () {
      final app = copyAppTree();

      final report = IdentitySync(
        app,
        configOf(app),
        pubspecTarget: _FakeTarget('pubspec', []),
        platformTargets: const [],
        scan: _ExplodingScan(),
      ).run(staleCheck: false);

      expect(report.stale, isEmpty);
    });

    test('runs the real targets when none are injected', () {
      final app = copyAppTree();
      renameToKomiro(app);

      final report = IdentitySync(app, configOf(app)).run();

      expect(report.wroteAnything, isTrue);
      expect(report.stale, isNotEmpty);
      expect(
        File(app.linuxApplication).readAsStringSync(),
        isNot(contains('epist')),
      );
      expect(IdentitySync(app, configOf(app)).run().wroteAnything, isFalse);
    });
  });
}
