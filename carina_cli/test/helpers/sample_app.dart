import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Copies the fixture app into a fresh temp directory and returns it.
///
/// Every mutation case edits the copy, so the checked-in tree stays clean and
/// the cases stay independent of each other's order.
TargetApp copySampleApp() {
  final target = Directory.systemTemp.createTempSync('carina_cli_app_');
  addTearDown(() => target.deleteSync(recursive: true));
  _copyDirectory(Directory('test/fixtures/sample_app'), target.path);
  return TargetApp.at(target.path);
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
