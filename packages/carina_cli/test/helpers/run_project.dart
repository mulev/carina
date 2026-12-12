import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/run/run_command.dart';
import 'package:path/path.dart' as p;

import 'all_suites_project.dart';
import 'integration_project.dart';
import 'recording_process_starter.dart';
import 'sample_app.dart';

/// A temp app whose `carina.yaml` carries [run], written as it would be in
/// the file.
///
/// The empty default is the app that declares no `run:` block at all, which
/// is komiro's shape and the one every default has to survive.
TargetApp appWithRun({String run = ''}) {
  final app = copySampleApp();
  if (run.isNotEmpty) {
    final file = File(app.carinaYaml);
    file.writeAsStringSync('${file.readAsStringSync()}\n$run\n');
  }
  return app;
}

/// Where `carina run` keeps [app]'s transcripts: under the real path of its
/// root, so a `/.` or a symlink in the root never reaches the printed path.
String runLogDir(TargetApp app) => p.join(
  Directory(app.root).resolveSymbolicLinksSync(),
  'test_logs',
  'debug_output',
);

/// One launch a case asked for, with everything it was asked with.
typedef RecordedLaunch = ({
  String executable,
  List<String> arguments,
  String? workingDirectory,
});

/// An `InheritedSpawn` that starts nothing and remembers the launch.
///
/// The whole command is assertable through it: `carina run` hands the
/// terminal to one child and reads none of its bytes while it runs, so the
/// argv, the exit code and the transcript the child leaves behind are the
/// entire contract.
class RecordingSpawn {
  /// Answers every launch with [code], the way a finished `flutter run` does,
  /// after leaving [writes] where `script` keeps its transcript.
  RecordingSpawn({this.code = 0, this.writes});

  /// What the fake child exits with. Negative is a signalled child.
  final int code;

  /// The bytes the fake `script` records before it exits, written to its
  /// transcript argument (`argv[1]`). Null is a `script` that never opened
  /// one.
  final List<int>? writes;

  /// Every launch, in order.
  final List<RecordedLaunch> calls = [];

  /// The arguments of the one launch that happened.
  List<String> get argv => calls.single.arguments;

  /// The spawn itself, passed as `spawn:` to a [RunCommand].
  Future<int> call(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    calls.add((
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
    ));
    if (writes != null) File(arguments[1]).writeAsBytesSync(writes!);
    return code;
  }
}

/// A host answering the device scan `carina run` performs, spawning nothing.
///
/// The standard matrix: one physical Android phone and one booted iOS
/// simulator, which is the pair that makes the physical-first ordering
/// observable. [devices] replaces it outright.
RecordingProcessStarter runHost({List<StubDevice>? devices}) => integrationHost(
  devices:
      devices ??
      [
        stubDevice(fixturePhone, platform: 'android-arm64', name: 'Pixel 8'),
        stubDevice(fixtureSimulator, platform: 'ios', virtual: true),
      ],
  simulators: const {fixtureSimulator: 'Booted'},
);

/// Runs `carina run <args> --root <app>` in process and captures what it
/// printed.
///
/// [root] replaces the `--root` value, which a case spells relatively to
/// prove the command resolves it. [interactive] is false by default so a
/// case never reaches the picker's terminal prompt: a suite that could block
/// on `/dev/tty` would hang on the one machine that has one.
Future<({int code, String out})> runCarinaRun(
  List<String> args, {
  required TargetApp app,
  required RecordingSpawn spawn,
  RecordingProcessStarter? starter,
  String? root,
  bool darwin = true,
  bool interactive = false,
}) async {
  final printed = StringBuffer();
  final runner = CommandRunner<int>('carina', 'test runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(
      RunCommand(
        spawn: spawn.call,
        starter: (starter ?? runHost()).call,
        darwin: darwin,
        interactive: interactive,
      ),
    );
  final code = await runZoned(
    () => runner.run(['run', ...args, '--root', root ?? app.root]),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );
  return (code: code ?? 0, out: printed.toString());
}
