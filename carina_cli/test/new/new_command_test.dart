import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:carina_cli/src/new/new_command.dart';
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

/// Stands in for the Flutter SDK, writing the one file this case is about.
///
/// `flutter create` and `dart format` do nothing here; `flutter pub get`
/// writes `ios/Podfile`, which is where it comes from in a real run — Flutter
/// injects it for an app with plugins, so it does not exist a moment earlier.
Future<ProcessResult> _toolchainRun(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  Map<String, String>? environment,
}) async {
  if (arguments.take(2).join(' ') == 'pub get') {
    File(p.join(workingDirectory!, 'ios', 'Podfile'))
      ..createSync(recursive: true)
      ..writeAsStringSync(_flutterPodfile);
  }
  return ProcessResult(0, 0, '', '');
}

/// Runs `carina new` with the stubbed toolchain above and returns the app root.
Future<String> _generate(List<String> argv) async {
  final workspace = Directory.systemTemp.createTempSync('carina_new_order_');
  addTearDown(() => workspace.deleteSync(recursive: true));
  final runner = CommandRunner<int>('carina', 'test runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(NewCommand(toolchain: const FlutterToolchain(_toolchainRun)));

  final code = await runner.run(['--root', workspace.path, 'new', ...argv]);

  expect(code, 0);
  return p.join(workspace.path, argv.first);
}

void main() {
  test('the integration rig lands in the Podfile pub get just wrote', () async {
    final appRoot = await _generate([
      'demo_full',
      '--org',
      'com.example',
      '--integration-tests',
    ]);

    expect(
      File(p.join(appRoot, 'ios', 'Podfile')).readAsStringSync(),
      contains("'Debug-fixtures' => :debug"),
      reason:
          'carina new must sync after pub get: the Podfile does not exist '
          'before it, so a sync that runs first leaves the flavored build '
          'configurations unmapped and carina sync --dry-run exits 1 on the '
          'app carina new just handed back',
    );
  });
}
