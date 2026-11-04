import 'dart:io';

import 'package:args/args.dart';
import 'package:carina_cli/src/new/app_options.dart';
import 'package:carina_cli/src/new/app_variables.dart';
import 'package:carina_cli/src/new/flutter_toolchain.dart';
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
}
