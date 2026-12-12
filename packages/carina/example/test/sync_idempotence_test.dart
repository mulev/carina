@Tags(['cli'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Build output and package caches: regenerated, never synced.
const _skipped = {
  '.dart_tool',
  '.gradle',
  'build',
  'Pods',
  'test_logs',
  'ephemeral',
};

/// A change detector, not a digest.
///
// ponytail: FNV-1a over the bytes, because the example package declares no
// crypto dependency and this only has to notice that a file moved. Swap in
// sha256 if a snapshot ever has to be compared across machines.
int _fingerprint(List<int> bytes) {
  var hash = 0xcbf29ce484222325;
  for (final byte in bytes) {
    hash = (hash ^ byte) * 0x100000001b3;
    hash &= 0xFFFFFFFFFFFFFFFF;
  }
  return hash;
}

/// Every file under [root] that `carina sync` could write, by content.
Map<String, int> snapshot(Directory root) {
  final taken = <String, int>{};
  for (final entity in root.listSync(recursive: true)) {
    if (entity is! File) continue;
    final relative = p.relative(entity.path, from: root.path);
    if (p.split(relative).any(_skipped.contains)) continue;
    taken[relative] = _fingerprint(entity.readAsBytesSync());
  }
  return taken;
}

/// Copies the reference app into a throwaway directory.
///
/// `--root` is why this works on a copy: the suite must not mutate the tree
/// the rest of the phase measures.
Directory copyExample() {
  final source = Directory.current;
  final target = Directory.systemTemp.createTempSync('carina_sync_');
  addTearDown(() {
    if (target.existsSync()) target.deleteSync(recursive: true);
  });
  for (final entity in source.listSync(recursive: true)) {
    final relative = p.relative(entity.path, from: source.path);
    if (p.split(relative).any(_skipped.contains)) continue;
    if (entity is Directory) {
      Directory(p.join(target.path, relative)).createSync(recursive: true);
    } else if (entity is File) {
      final copy = File(p.join(target.path, relative))
        ..parent.createSync(recursive: true);
      entity.copySync(copy.path);
    }
  }
  return target;
}

/// Runs `carina sync` against [app], from packages/carina_cli.
Future<ProcessResult> runSync(Directory app, {bool dryRun = false}) =>
    Process.run(
      'dart',
      [
        'run',
        'bin/carina.dart',
        '--root',
        app.path,
        'sync',
        if (dryRun) '--dry-run',
      ],
      workingDirectory: p.join(
        Directory.current.parent.parent.path,
        'carina_cli',
      ),
    );

void main() {
  test(
    'carina sync is idempotent on the reference app',
    () async {
      final work = copyExample();

      // Put the tree out of step with carina.yaml, so a sync that does nothing
      // at all is visible as a failure rather than passing as a no-op.
      final pubspec = File(p.join(work.path, 'pubspec.yaml'));
      pubspec.writeAsStringSync(
        pubspec.readAsStringSync().replaceFirst(
          RegExp('^description:.*', multiLine: true),
          'description: "stale"',
        ),
      );
      final drifted = snapshot(work);

      final first = await runSync(work);
      expect(first.exitCode, 0, reason: '${first.stdout}${first.stderr}');

      final afterFirst = snapshot(work);
      expect(
        afterFirst,
        isNot(drifted),
        reason: 'sync changed nothing at all — it is not running',
      );
      expect(pubspec.readAsStringSync(), contains('a garden, not a bookshelf'));

      final second = await runSync(work);
      expect(second.exitCode, 0, reason: '${second.stdout}${second.stderr}');
      expect(snapshot(work), afterFirst);

      // Phase 28's own drift gate, asked the same question a second way:
      // --dry-run exits 1 when anything would still change.
      final dry = await runSync(work, dryRun: true);
      expect(dry.exitCode, 0, reason: '${dry.stdout}${dry.stderr}');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
