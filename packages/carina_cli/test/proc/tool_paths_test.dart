import 'dart:io';

import 'package:carina_cli/src/proc/tool_paths.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// An app root carrying the link `fvm install` leaves behind.
String _linkedApp() {
  final workspace = Directory.systemTemp.createTempSync('carina_tool_paths_');
  addTearDown(() => workspace.deleteSync(recursive: true));
  final app = p.join(workspace.path, 'demo_app');
  for (final tool in ['flutter', 'dart']) {
    File(
      p.join(app, '.fvm', 'flutter_sdk', 'bin', tool),
    ).createSync(recursive: true);
  }
  return app;
}

void main() {
  test('a linked app resolves the tool to its own pinned SDK', () {
    final app = _linkedApp();

    expect(
      toolPath('flutter', app),
      p.join(app, '.fvm', 'flutter_sdk', 'bin', 'flutter'),
    );
    expect(
      toolPath('dart', app),
      p.join(app, '.fvm', 'flutter_sdk', 'bin', 'dart'),
    );
  });

  test('a root with no link falls back to the bare tool name', () {
    final workspace = Directory.systemTemp.createTempSync('carina_bare_');
    addTearDown(() => workspace.deleteSync(recursive: true));

    expect(toolPath('flutter', workspace.path), 'flutter');
    expect(
      toolPath('dart', workspace.path),
      'dart',
      reason:
          'the bare name is what every call did before fvm existed, and '
          'it is also how fvmInstall reads "there is no link"',
    );
  });

  test('a relative app root still names the tool absolutely', () {
    final app = _linkedApp();
    final relative = p.relative(app, from: Directory.current.path);

    final executable = toolPath('flutter', relative);

    expect(
      p.isAbsolute(executable),
      isTrue,
      reason:
          "Process.start resolves a relative executable against the child's "
          "workingDirectory, not this process's, so `--root .` looked for the "
          'SDK one directory deeper than it is',
    );
    expect(
      File(executable).existsSync(),
      isTrue,
      reason: 'the absolute path must still reach the linked SDK',
    );
  });
}
