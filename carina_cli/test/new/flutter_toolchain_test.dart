import 'dart:io';

import 'package:args/args.dart';
import 'package:carina_cli/src/new/app_variables.dart';
import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

AppVariables _vars(List<String> argv) {
  final parser = ArgParser();
  declareAppOptions(parser);
  return AppVariables.fromArgs(parser.parse(argv));
}

/// Records what it was asked to run and answers with scripted exit codes.
class _FakeRunner {
  _FakeRunner({this.exitCodes = const {}});

  final Map<String, int> exitCodes;
  final List<String> calls = [];

  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    final line = '$executable ${arguments.join(' ')} @$workingDirectory';
    calls.add(line);
    final code = exitCodes[arguments.first] ?? 0;
    return ProcessResult(
      0,
      code,
      '',
      code == 0 ? '' : 'boom: ${arguments.first}',
    );
  }
}

/// A generated app that already carries the link `fvm install` leaves behind.
///
/// Returns its root; the parent is one level up, which is where
/// `flutter create <name>` is run from.
String _linkedApp() {
  final workspace = Directory.systemTemp.createTempSync('carina_linked_');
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
  test(
    'runs create, then pub get, then format, each where it belongs',
    () async {
      final runner = _FakeRunner();
      final toolchain = FlutterToolchain(runner.run);

      await toolchain.create(
        _vars(['demo_app', '--org', 'com.acme']),
        '/tmp/work',
      );
      await toolchain.pubGet('/tmp/work/demo_app');
      await toolchain.format('/tmp/work/demo_app');

      expect(runner.calls, [
        'flutter create --org com.acme --project-name demo_app '
            '--platforms ios,android demo_app @/tmp/work',
        'flutter pub get @/tmp/work/demo_app',
        'dart format . @/tmp/work/demo_app',
      ]);
    },
  );

  test('a failed create carries its exit code out', () async {
    final runner = _FakeRunner(exitCodes: {'create': 64});
    final toolchain = FlutterToolchain(runner.run);

    await expectLater(
      toolchain.create(_vars(['demo_app']), '/tmp/work'),
      throwsA(
        isA<ToolchainFailure>().having((f) => f.exitCode, 'exitCode', 64),
      ),
    );
  });

  test('a failed format surfaces what the tool said', () async {
    final runner = _FakeRunner(exitCodes: {'format': 65});
    final toolchain = FlutterToolchain(runner.run);

    await expectLater(
      toolchain.format('/tmp/work/demo_app'),
      throwsA(
        isA<ToolchainFailure>().having(
          (f) => f.toString(),
          'message',
          contains('boom: format'),
        ),
      ),
    );
  });

  test('a linked app runs the SDK its own pin materialized', () async {
    final runner = _FakeRunner();
    final toolchain = FlutterToolchain(runner.run);
    final app = _linkedApp();
    final bin = p.join(app, '.fvm', 'flutter_sdk', 'bin');

    await toolchain.create(
      _vars(['demo_app', '--org', 'com.acme']),
      p.dirname(app),
    );
    await toolchain.pubGet(app);
    await toolchain.format(app);

    expect(runner.calls.map((call) => call.split(' ').first), [
      p.join(bin, 'flutter'),
      p.join(bin, 'flutter'),
      p.join(bin, 'dart'),
    ]);
  });

  test('a relative app root still names the SDK absolutely', () async {
    final runner = _FakeRunner();
    final app = _linkedApp();
    final relative = p.relative(app, from: Directory.current.path);

    await FlutterToolchain(runner.run).pubGet(relative);

    final executable = runner.calls.single.split(' ').first;
    expect(
      p.isAbsolute(executable),
      isTrue,
      reason:
          "Process.run resolves a relative executable against the child's "
          "workingDirectory, not this process's, so `carina new --root .` "
          'looked for the SDK one directory deeper than it is',
    );
    expect(
      File(executable).existsSync(),
      isTrue,
      reason: 'the absolute path must still reach the linked SDK',
    );
  });

  test('fvm install runs in the app whose pin it reads', () async {
    final runner = _FakeRunner();
    final app = _linkedApp();

    expect(await FlutterToolchain(runner.run).fvmInstall(app), isNull);
    expect(runner.calls, ['fvm install --skip-pub-get @$app']);
  });

  test('an install that left no link is reported, not trusted', () async {
    final runner = _FakeRunner();

    expect(
      await FlutterToolchain(runner.run).fvmInstall('/tmp/work/demo_app'),
      'it left no .fvm/flutter_sdk',
      reason:
          'the link, not the exit code, is what the toolchain then runs out '
          'of — an fvm that exits 0 without linking must not pass silently',
    );
  });

  test('a machine with no fvm reports it instead of throwing', () async {
    Future<ProcessResult> absent(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
      Map<String, String>? environment,
    }) async => throw ProcessException(executable, arguments, 'not found', 2);

    expect(await FlutterToolchain(absent).fvmInstall('/tmp/work'), 'not found');
  });

  test('a failed fvm install carries what the tool said', () async {
    final runner = _FakeRunner(exitCodes: {'install': 1});

    expect(
      await FlutterToolchain(runner.run).fvmInstall('/tmp/work'),
      'boom: install',
    );
  });
}
