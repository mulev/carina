import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/run_project.dart';

/// The transcript `script` was told to write — its second argument.
String _transcript(List<String> argv) => argv[1];

/// What flutter_tools leaves in the pty when a status line spins and a
/// colored line replaces it: frames and backspaces, `\r ESC[K`, then color.
const _raw = 'Running Xcode build...    ⡠\b⠤\r\x1B[K\x1B[36mdone\x1B[39m\r\n';

void main() {
  group('the transcript', () {
    test('is rendered to plain text once the session ends', () async {
      final spawn = RecordingSpawn(writes: utf8.encode(_raw));

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(run.code, 0, reason: run.out);
      expect(File(_transcript(spawn.argv)).readAsStringSync(), 'done\n');
    });

    test('is rendered after an interrupted session too', () async {
      final spawn = RecordingSpawn(code: -2, writes: utf8.encode(_raw));

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(run.code, 130);
      expect(File(_transcript(spawn.argv)).readAsStringSync(), 'done\n');
    });

    test('is rendered after a failing session, whose code passes '
        'through', () async {
      final spawn = RecordingSpawn(code: 3, writes: utf8.encode(_raw));

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(run.code, 3);
      expect(File(_transcript(spawn.argv)).readAsStringSync(), 'done\n');
    });

    test('a launch that never wrote one leaves no file and passes the '
        'code through', () async {
      final spawn = RecordingSpawn(code: 3);

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(run.code, 3);
      expect(File(_transcript(spawn.argv)).existsSync(), isFalse);
    });

    test('malformed UTF-8 renders as U+FFFD instead of failing', () async {
      final spawn = RecordingSpawn(
        writes: [...utf8.encode('ok '), 0xFF, ...utf8.encode('\n')],
      );

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(run.code, 0, reason: run.out);
      expect(File(_transcript(spawn.argv)).readAsStringSync(), 'ok \uFFFD\n');
    });

    test('a --root ending in /. still prints a path with no /./', () async {
      final spawn = RecordingSpawn();
      final app = appWithRun();

      final run = await runCarinaRun(
        const [],
        app: app,
        spawn: spawn,
        root: p.join(app.root, '.'),
      );

      expect(run.code, 0, reason: run.out);
      final transcript = _transcript(spawn.argv);
      expect(transcript, isNot(contains('/./')));
      expect(p.dirname(transcript), runLogDir(app));
      expect(run.out, contains('Log:     $transcript'));
    });

    test('a transcript that cannot be rewritten stays raw and the code '
        'passes through', () async {
      final spawn = _LockedTranscript(code: 3, writes: utf8.encode(_raw));

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(run.code, 3, reason: run.out);
      final transcript = _transcript(spawn.argv);
      expect(File(transcript).readAsStringSync(), _raw);
      expect(Directory(p.dirname(transcript)).listSync(), hasLength(1));
    });
  });
}

/// A `script` that leaves its transcript where nothing may rewrite it: the
/// file and its directory are read-only once the session ends.
class _LockedTranscript extends RecordingSpawn {
  _LockedTranscript({super.code, super.writes});

  @override
  Future<int> call(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final code = await super.call(
      executable,
      arguments,
      workingDirectory: workingDirectory,
    );
    final dir = p.dirname(arguments[1]);
    Process.runSync('chmod', ['a-w', arguments[1], dir]);
    // Runs before the sample app's own teardown deletes the tree.
    addTearDown(() => Process.runSync('chmod', ['u+w', dir]));
    return code;
  }
}
