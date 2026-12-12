import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/sync/sync_report.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The carina checkout these suites run in.
///
/// `dart test` runs with the package root as its working directory, and
/// `carina_cli` sits at `packages/carina_cli`, two levels below the repo root
/// — which is where `.fvm/`, `.envrc`, `validate` and the pinned SDK live.
/// Generated apps depend on this checkout by path, and every spawn of an SDK
/// tool resolves against it.
final String carinaRoot = Directory.current.parent.parent.path;

/// Runs the CLI the way the `carina` executable does, capturing what it
/// printed so a case can assert on the report rather than on internals.
Future<({int code, String out})> runCarina(List<String> args) async {
  final printed = StringBuffer();
  final code = await runZoned(
    () => CarinaCommandRunner().run(args),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );
  return (code: code ?? 0, out: printed.toString());
}

/// Copies the fixture app into a fresh temp directory and returns it.
///
/// Every mutation case edits the copy, so the checked-in tree stays clean and
/// the cases stay independent of each other's order.
TargetApp copySampleApp() {
  final target = Directory.systemTemp.createTempSync('carina_cli_app_');
  addTearDown(() => _deleteSettled(target));
  _copyDirectory(Directory('test/fixtures/sample_app'), target.path);
  return TargetApp.at(target.path);
}

/// Deletes [directory], retrying while files are still landing in it.
///
/// An interrupted `carina test` returns 130 while its suite is still
/// suspended on the child it killed, and that suite's run log can be opened
/// in this tree a moment after the command returned. A delete that races the
/// open fails with "Directory not empty"; one that waits for it does not.
Future<void> _deleteSettled(Directory directory) async {
  for (var attempt = 1; ; attempt++) {
    try {
      directory.deleteSync(recursive: true);
      return;
    } on FileSystemException {
      if (attempt == 5) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}

/// Copies the identity fixture tree into a fresh temp directory.
///
/// The tree is fablum's own native projects, drift included, which is what
/// makes a sync case a regression oracle rather than a miniature.
TargetApp copyAppTree() {
  final target = Directory.systemTemp.createTempSync('carina_cli_tree_');
  addTearDown(() => target.deleteSync(recursive: true));
  _copyDirectory(Directory('test/fixtures/app_tree'), target.path);
  return TargetApp.at(target.path);
}

/// Copies the `flutter create` fixture tree into a fresh temp directory.
///
/// The native projects are the ones Flutter 3.44.7 writes, verbatim and
/// flavorless, which is the state every app `carina new` generates starts
/// from.
TargetApp copyFlutterCreateApp() {
  final target = Directory.systemTemp.createTempSync('carina_cli_created_');
  addTearDown(() => target.deleteSync(recursive: true));
  _copyDirectory(Directory('test/fixtures/flutter_create_app'), target.path);
  return TargetApp.at(target.path);
}

/// Parses the `carina.yaml` at the root of [app].
CarinaYaml configOf(TargetApp app) => CarinaYaml.parse(
  File(app.carinaYaml).readAsStringSync(),
  path: app.carinaYaml,
);

/// Rewrites [app]'s `carina.yaml` to the komiro identity, the rename every
/// sync case drives towards.
void renameToKomiro(TargetApp app) {
  final file = File(app.carinaYaml);
  file.writeAsStringSync(
    file
        .readAsStringSync()
        .replaceAll('fablum', 'komiro')
        .replaceAll('Fablum', 'Komiro')
        .replaceAll(
          'previous_names: [epist]',
          'previous_names: [fablum, epist]',
        ),
  );
}

/// Declares the `scripts:` [facets] in [app]'s `carina.yaml`, which ships the
/// key absent — the opt-in default every other suite relies on.
void declareFacets(TargetApp app, String facets) {
  final file = File(app.carinaYaml);
  file.writeAsStringSync('${file.readAsStringSync()}\nscripts: [$facets]\n');
}

/// Declares the `tests:` block's [flavor] in [app]'s `carina.yaml`, the
/// statement that turns on the Gradle and Xcode flavor scaffolding.
void declareTestFlavor(TargetApp app, String flavor) {
  final file = File(app.carinaYaml);
  file.writeAsStringSync(
    '${file.readAsStringSync()}\ntests:\n  flavor: $flavor\n',
  );
}

/// Performs [changes] the way `IdentitySync` does, so a case can run one
/// target twice and assert the second run is a no-op.
void applyChanges(List<SyncChange> changes) {
  for (final change in changes.where((c) => c.isWrite)) {
    final file = File(change.path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(change.after);
  }
}

/// Rewrites [path], replacing every occurrence of [from] with [to].
void editFile(String path, String from, String to) {
  final file = File(path);
  final source = file.readAsStringSync();
  if (!source.contains(from)) throw ArgumentError('not in $path: $from');
  file.writeAsStringSync(source.replaceAll(from, to));
}

void _copyDirectory(Directory source, String targetRoot) {
  for (final entity in source.listSync(recursive: true)) {
    final relative = p.relative(entity.path, from: source.path);
    final destination = p.join(targetRoot, relative);
    if (entity is Directory) {
      Directory(destination).createSync(recursive: true);
    } else if (entity is File) {
      Directory(p.dirname(destination)).createSync(recursive: true);
      entity.copySync(destination);
    }
  }
}
