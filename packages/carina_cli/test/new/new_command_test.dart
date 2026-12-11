import 'dart:io';
import 'dart:async';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:carina_cli/src/new/new_command.dart';
import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The Podfile `flutter pub get` writes for an app with plugins: Flutter's
/// own, carrying the three unflavored build configurations and nothing else.
const _flutterPodfile = '''
platform :ios, '13.0'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}
''';

/// Stands in for the Flutter SDK, recording what it was asked to run.
///
/// `flutter create` and `dart format` do nothing here; `flutter pub get`
/// writes `ios/Podfile`, which is where it comes from in a real run — Flutter
/// injects it for an app with plugins, so it does not exist a moment earlier.
class _FakeToolchain {
  _FakeToolchain({this.hasFvm = true});

  /// Whether this machine has `fvm`. Without it the process does not start.
  final bool hasFvm;

  /// What it was asked to run, in order.
  final List<String> calls = [];

  /// Whether `<app>/.fvmrc` was on disk when `fvm install` ran — fvm reads
  /// that file to know which version to link, so a seed that lands later
  /// links nothing.
  bool? pinSeenByFvm;

  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    if (p.basename(executable) == 'fvm') {
      if (!hasFvm) {
        throw ProcessException(executable, arguments, 'not found', 2);
      }
      pinSeenByFvm = File(p.join(workingDirectory!, '.fvmrc')).existsSync();
      // What the real `fvm install` leaves behind, and the only thing the
      // toolchain then reads to decide which SDK to run.
      File(
        p.join(workingDirectory, '.fvm', 'flutter_sdk', 'bin', 'flutter'),
      ).createSync(recursive: true);
    }
    calls.add('$executable ${arguments.join(' ')} @$workingDirectory');
    if (arguments.take(2).join(' ') == 'pub get') {
      File(p.join(workingDirectory!, 'ios', 'Podfile'))
        ..createSync(recursive: true)
        ..writeAsStringSync(_flutterPodfile);
    }
    return ProcessResult(0, 0, '', '');
  }
}

/// Runs `carina new` with [toolchain], returning the app root and what the
/// command printed.
Future<({String root, String out})> _generate(
  List<String> argv,
  _FakeToolchain toolchain,
) async {
  final workspace = Directory.systemTemp.createTempSync('carina_new_order_');
  addTearDown(() => workspace.deleteSync(recursive: true));
  final runner = CommandRunner<int>('carina', 'test runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(NewCommand(toolchain: FlutterToolchain(toolchain.run)));

  final printed = StringBuffer();
  final code = await runZoned(
    () => runner.run(['--root', workspace.path, 'new', ...argv]),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );

  expect(code, 0, reason: printed.toString());
  return (root: p.join(workspace.path, argv.first), out: printed.toString());
}

void main() {
  test('the integration rig lands in the Podfile pub get just wrote', () async {
    final app = await _generate([
      'demo_full',
      '--org',
      'com.example',
      '--integration-tests',
    ], _FakeToolchain());

    expect(
      File(p.join(app.root, 'ios', 'Podfile')).readAsStringSync(),
      contains("'Debug-fixtures' => :debug"),
      reason:
          'carina new must sync after pub get: the Podfile does not exist '
          'before it, so a sync that runs first leaves the flavored build '
          'configurations unmapped and carina sync --dry-run exits 1 on the '
          'app carina new just handed back',
    );
  });

  test('the pin is seeded and installed before the first command', () async {
    final toolchain = _FakeToolchain();

    final app = await _generate([
      'demo_app',
      '--org',
      'com.example',
    ], toolchain);

    expect(
      toolchain.calls.first,
      'fvm install --skip-pub-get @${app.root}',
      reason:
          'every Flutter command after this one resolves through '
          '<app>/.fvm/flutter_sdk, so the link has to exist before the '
          'first of them runs',
    );
    expect(toolchain.pinSeenByFvm, isTrue);
  });

  test('a machine with no fvm still generates a complete app', () async {
    final app = await _generate([
      'demo_app',
      '--org',
      'com.example',
    ], _FakeToolchain(hasFvm: false));

    expect(File(p.join(app.root, 'carina.yaml')).existsSync(), isTrue);
    expect(File(p.join(app.root, 'lib', 'carina.g.dart')).existsSync(), isTrue);
    expect(
      app.out,
      allOf(
        contains('fvm did not link Flutter ${SupportedToolchain.flutter}'),
        contains('not found'),
        contains('cd demo_app && fvm install'),
      ),
      reason:
          'the one line it prints is the whole remedy a developer gets, so '
          'it has to name the pin, what stopped fvm, and the fix',
    );
  });
}
