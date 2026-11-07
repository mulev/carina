@Timeout(Duration(minutes: 5))
library;

import 'dart:io';

import 'package:carina_cli/src/proc/tool_paths.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

/// The `bin/carina.dart` this suite drives, by absolute path so a case can run
/// it from any working directory.
final String _executable = p.absolute('bin', 'carina.dart');

/// The fixture app, with its dependencies already resolved.
///
/// The resolution step is not what this suite is about, and a fixture tree is
/// never a git checkout, so the marker `DependencyResolution` reads for is
/// written rather than earned.
String _resolvedApp() {
  final app = copyFlutterCreateApp();
  File(p.join(app.root, '.dart_tool', 'package_config.json'))
    ..createSync(recursive: true)
    ..writeAsStringSync('{"configVersion": 2, "packages": []}');
  return app.root;
}

/// The `dart` that compiles `bin/carina.dart`, by absolute path.
///
/// Not the bare name: `Process.runSync` resolves that through the child's
/// `PATH`, and `~/.fvm-shim` resolves by walking up from the child's
/// *working directory*. The sibling-directory case below runs from a temp
/// tree, which is outside every fvm project, so a bare name there is the
/// machine's global SDK — too old to read this package's `sdk: ^3.12.0`.
final String _dart = toolPath('dart', carinaRoot);

ProcessResult _carina(List<String> arguments, {required String from}) =>
    Process.runSync(_dart, [
      'run',
      _executable,
      ...arguments,
    ], workingDirectory: from);

void main() {
  test('a run with both branches skipped exits 0 and leaves a log', () {
    final root = _resolvedApp();

    final run = _carina([
      '--root',
      root,
      'test',
      'native',
      '--skip-android',
      '--skip-ios',
    ], from: Directory.current.path);

    expect(run.exitCode, 0, reason: '${run.stdout}${run.stderr}');
    final logs = Directory(p.join(root, 'test_logs', 'native'));
    expect(logs.listSync(), hasLength(1));
  });

  test('--root from a sibling directory behaves identically', () {
    final root = _resolvedApp();

    // The form fablum and komiro use: carina invoked from the app's own tree
    // with a relative root, which is where an executable resolved against the
    // wrong directory shows up.
    final run = _carina([
      '--root',
      p.basename(root),
      'test',
      'native',
      '--skip-android',
      '--skip-ios',
    ], from: p.dirname(root));

    expect(run.exitCode, 0, reason: '${run.stdout}${run.stderr}');
    expect(
      Directory(p.join(root, 'test_logs', 'native')).listSync(),
      hasLength(1),
    );
  });

  test('an app with no Gradle wrapper fails instead of passing quietly', () {
    final root = _resolvedApp();

    final run = _carina([
      '--root',
      root,
      'test',
      'native',
      '--skip-ios',
    ], from: Directory.current.path);

    expect(run.exitCode, 1);
    expect('${run.stdout}${run.stderr}', contains('--skip-android'));
  });
}
