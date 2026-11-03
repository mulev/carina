import 'package:carina_cli/src/sync/sync_report.dart';
import 'package:test/test.dart';

void main() {
  const root = '/tmp/app';

  SyncChange rewrite(String path, String summary) => SyncChange.write(
    '$root/$path',
    before: 'before',
    after: 'after',
    summary: summary,
  );

  group('SyncChange', () {
    test('a note is not a write', () {
      const note = SyncChange.note('$root/ios/Runner/es.lproj', 'no directory');

      expect(note.isWrite, isFalse);
      expect(note.summary, 'no directory');
    });

    test('a rewrite landing the bytes it found is not a write', () {
      const unchanged = SyncChange.write(
        '$root/pubspec.yaml',
        before: 'name: komiro',
        after: 'name: komiro',
        summary: 'name',
      );

      expect(unchanged.isWrite, isFalse);
    });

    test('a change is not executable unless it says so', () {
      const note = SyncChange.note('$root/validate', 'no runner');
      const plain = SyncChange.write(
        '$root/validators.conf',
        before: '',
        after: 'phase-exit | static | true\n',
        summary: 'missing',
      );
      const script = SyncChange.write(
        '$root/validate',
        before: '',
        after: '#!/bin/sh\n',
        summary: 'missing',
        executable: true,
      );

      expect(note.executable, isFalse);
      expect(plain.executable, isFalse);
      expect(script.executable, isTrue);
      expect(script.isWrite, isTrue);
    });
  });

  group('SyncReport', () {
    test('wroteAnything is false when every change is a no-op', () {
      const report = SyncReport(
        root: root,
        changes: [SyncChange.note('$root/pubspec.yaml', 'nothing to do')],
        skipped: [],
        stale: [],
      );

      expect(report.wroteAnything, isFalse);
      expect(report.exitCode, 0);
    });

    test('exitCode is 1 in dry-run mode when any change is a write', () {
      final changes = [rewrite('pubspec.yaml', 'name')];

      expect(
        SyncReport(
          root: root,
          changes: changes,
          skipped: const [],
          stale: const [],
          dryRun: true,
        ).exitCode,
        1,
      );
      expect(
        SyncReport(
          root: root,
          changes: changes,
          skipped: const [],
          stale: const [],
        ).exitCode,
        0,
      );
    });

    test('a dry run over a clean tree still exits 0', () {
      const report = SyncReport(
        root: root,
        changes: [],
        skipped: [],
        stale: [],
        dryRun: true,
      );

      expect(report.exitCode, 0);
    });

    test('renders changes grouped by file, in target order', () {
      final report = SyncReport(
        root: root,
        changes: [
          rewrite('pubspec.yaml', 'name, description, version'),
          rewrite('ios/Runner/Info.plist', 'CFBundleDisplayName'),
          rewrite('ios/Runner/Info.plist', 'CFBundleName'),
        ],
        skipped: const ['linux'],
        stale: const [
          StaleArtifact(
            StaleKind.orphanFile,
            'fablum.iml',
            detail: 'names fablum, the app is komiro',
            fix: 'delete it; the IDE regenerates it',
          ),
        ],
      );

      expect(report.render(), '''
pubspec.yaml
  name, description, version
ios/Runner/Info.plist
  CFBundleDisplayName
  CFBundleName

skipped, not in platforms: linux

stale, sync reports these and changes none:
  fablum.iml — names fablum, the app is komiro
      fix: delete it; the IDE regenerates it''');
    });

    test('says so when there was nothing to change', () {
      const report = SyncReport(
        root: root,
        changes: [],
        skipped: [],
        stale: [],
      );

      expect(report.render(), 'already in sync');
    });
  });
}
