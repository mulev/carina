import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../devices/device.dart';
import '../devices/device_picker.dart';
import '../devices/device_scan.dart';
import '../doctor/target_app.dart';
import '../new/flutter_toolchain.dart';
import '../proc/inherited_process.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../proc/tool_paths.dart';
import '../schema/carina_yaml.dart';
import 'transcript_render.dart';

/// Launches the app's debug build on a resolved device, under a `script(1)`
/// transcript.
///
/// The port of `run_debug.sh`. Device, flavor and defines are resolved in
/// Dart; the launch itself goes through `script -q <log> flutter run …` with
/// inherited stdio, because `flutter run` enables its single-key commands
/// only on a terminal and any piped mode that could tee the bytes takes them
/// away.
class RunCommand extends Command<int> {
  /// Registers the option surface.
  ///
  /// [spawn] and [starter] are the two process seams — the launch and the
  /// device scan — so a suite asserts the argv without starting anything.
  /// [darwin] and [interactive] default to this host's answers; a suite
  /// names them, because the non-Darwin refusal has to be reachable from a
  /// Mac and because a case must never reach the picker's terminal prompt.
  RunCommand({
    this._spawn = startInherited,
    this._starter = Process.start,
    this._interactive,
    bool? darwin,
  }) : _darwin = darwin ?? Platform.isMacOS {
    argParser
      ..addOption('device', abbr: 'd', help: 'Run on this device id.')
      ..addMultiOption(
        'dart-define',
        help: 'Passed to flutter run verbatim, as KEY=value. Repeatable.',
      )
      ..addOption(
        'flavor',
        help: "Build this flavor, overriding carina.yaml's `run.flavor`.",
      );
  }

  final InheritedSpawn _spawn;
  final ProcessStarter _starter;
  final bool _darwin;
  final bool? _interactive;

  @override
  String get name => 'run';

  @override
  String get description =>
      'Launch the app in debug mode on a device, with the session captured '
      'to a transcript.';

  @override
  String get invocation =>
      'carina run [-d <device>] [--flavor <name>] [--dart-define KEY=value]';

  @override
  Future<int> run() async {
    if (!_darwin) {
      print(
        '  ✗ carina run needs BSD script(1), which ships on macOS. '
        "Linux's util-linux script takes `script -q -e -c \"<cmd>\" <file>`, "
        'and that branch is deliberately unwritten until a Linux dev path '
        'exists. Run this on macOS, or launch by hand: '
        'flutter run -d <device>.',
      );
      return 1;
    }

    final root = globalResults!['root']! as String;
    final app = TargetApp.at(root);
    if (!File(app.carinaYaml).existsSync()) {
      print('  ✗ no carina.yaml at $root.');
      return 2;
    }
    final CarinaYaml config;
    try {
      config = CarinaYaml.parse(
        File(app.carinaYaml).readAsStringSync(),
        path: app.carinaYaml,
      );
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    // A named file that is missing is a configuration error the caller fixes,
    // not the Makefile's silent `$(wildcard …)` skip: a block that names one
    // has asserted it exists, and launching without the app's keys produces a
    // confusing runtime failure instead of a clear one.
    final defineFile = config.run.dartDefineFile;
    if (defineFile != null && !File(p.join(root, defineFile)).existsSync()) {
      print(
        '  ✗ carina.yaml names run.dart_define_file: $defineFile, and '
        '${p.join(root, defineFile)} does not exist. Create it, or drop the '
        'key.',
      );
      return 2;
    }

    final device = await _device(root);
    if (device == null) return 1;

    // Fablum's flat layout, byte for byte (`scripts/run_debug.sh:31-32`):
    // this directory is handed to the app as DEBUG_LOG_DIR, and its own sink
    // opens a second file inside it once the build lands. It is the real
    // path of `--root`: `--root` is `.` by default, the define is read by a
    // process with a working directory of its own, and `p.absolute` alone
    // would print `<root>/./test_logs`. Resolved by the filesystem, never
    // `p.normalize`d — `proc/tool_paths.dart` says why.
    final logDir = p.join(
      Directory(root).resolveSymbolicLinksSync(),
      'test_logs',
      'debug_output',
    );
    Directory(logDir).createSync(recursive: true);
    final transcript = p.join(logDir, '${logStamp(DateTime.now())}.log');

    // Only a process that shares this filesystem can write that directory. An
    // iOS simulator runs on the host and can; an Android emulator is a VM with
    // its own storage, and a phone resolves the path against itself — measured
    // on `25028RN03Y`, which answered `/Users … Read-only file system`
    // (`carina-fqv`). `script(1)`'s transcript is the host's either way, so
    // nothing is lost by not asking.
    final mirrors =
        device.isVirtual && deviceFamily(device.targetPlatform) == 'ios';

    final flavor = argResults!.option('flavor') ?? config.run.flavor;
    final argv = [
      '-q',
      transcript,
      toolPath('flutter', root),
      'run',
      '-d',
      device.id,
      if (flavor != null) ...['--flavor', flavor],
      if (defineFile != null) '--dart-define-from-file=$defineFile',
      if (mirrors) '--dart-define=DEBUG_LOG_DIR=$logDir',
      for (final define in argResults!.multiOption('dart-define'))
        '--dart-define=$define',
    ];

    print('Device:  ${describeDevice(device)}');
    print('Log:     $transcript');
    if (!mirrors) {
      print(
        '         (no device-side log mirror: ${device.name} does not share '
        'this filesystem, so the transcript above is the whole session)',
      );
    }

    // The child owns the terminal, so Ctrl-C reaches it through the
    // foreground process group. Watching SIGINT here replaces this process's
    // default handler so carina outlives the child long enough to report its
    // code instead of dying first.
    final interrupts = ProcessSignal.sigint.watch().listen((_) {});
    final code = await _spawn('script', argv, workingDirectory: root);
    await interrupts.cancel();

    // `script` records every byte the pty received; the file a developer
    // opens should read the way the terminal looked. Absent when `script`
    // itself never started.
    final log = File(transcript);
    if (log.existsSync()) {
      log.writeAsStringSync(
        renderTranscript(
          utf8.decode(log.readAsBytesSync(), allowMalformed: true),
        ),
      );
    }

    // -2 (SIGINT) becomes 130, the POSIX convention.
    return code < 0 ? 128 - code : code;
  }

  /// The device this launch runs on, or null once it has said why there is
  /// none.
  ///
  /// The ordering and the prompt are `pickDevice`'s, so this command holds no
  /// comparison of its own.
  Future<Device?> _device(String root) async {
    final List<Device> candidates;
    try {
      candidates = await DeviceScan(starter: _starter).attached(appRoot: root);
    } on ToolchainFailure catch (error) {
      // An unreadable device list is an environment failure, never an empty
      // one.
      print('  ✗ $error');
      return null;
    }
    final wanted = argResults!.option('device');
    final device = pickDevice(
      candidates,
      explicitId: wanted,
      interactive: _interactive ?? hasTty(),
    );
    if (device == null) {
      print(
        wanted == null
            ? '  ✗ no device attached. Connect one, or start a simulator or '
                  'emulator — carina devices lists what carina sees.'
            : '  ✗ no attached device has id $wanted — carina devices lists '
                  'what carina sees.',
      );
    }
    return device;
  }
}
