import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/shots/shot_profile_capture.dart';
import 'package:carina_cli/src/shots/shots_command.dart';
import 'package:test/test.dart';

import 'integration_project.dart';
import 'recording_process.dart';
import 'recording_process_starter.dart';

/// The contract every `carina shots` case captures against.
const shotsContract = '''
{
  "profiles": {
    "iphone":  {"platform": "ios",     "match": "iPhone"},
    "android": {"platform": "android", "match": "android"}
  },
  "shots": {
    "S01": {"slug": "collection-grid", "state": "Grid",
            "devices": ["iphone", "android"], "theme": "light"},
    "S02": {"slug": "search-open", "state": "Search",
            "devices": ["iphone"], "theme": "light"}
  }
}
''';

/// The devices the scan sees, matching [shotsContract]'s two profiles.
const List<StubDevice> shotsDevices = [
  (id: 'UDID-1', name: 'iPhone 16 Pro', platform: 'ios', virtual: true),
  (
    id: 'emulator-5554',
    name: 'sdk gphone64 arm64',
    platform: 'android-arm64',
    virtual: true,
  ),
];

/// The two seams `carina shots` spawns through.
///
/// [run] answers everything a capture runs — the builds, the installs, the
/// status bar, the drive — and [start] answers the device scan, which goes
/// through `devices/` and therefore through the streaming seam.
typedef ShotsHost = ({
  RecordingProcessRunner run,
  RecordingProcessStarter start,
});

/// A project tree `carina shots` can be pointed at.
///
/// Carries a pubspec with the `carina_shots` dev_dependency, the contract and
/// a fixture directory — everything the command checks before it touches a
/// device. [flavors] declares that many product flavors in both native
/// projects, the way an app with an integration rig does; the default is the
/// flavorless app. [version] is what `carina.yaml` declares, so a case can
/// hand the delivery a `+build` suffix. [seedTest] writes the seed
/// entrypoint `carina shots --seed-test` runs.
String createShotsProject({
  bool withCarinaShots = true,
  String contract = shotsContract,
  List<String> flavors = const [],
  String version = '1.2.0',
  bool seedTest = false,
}) {
  final root = Directory.systemTemp.createTempSync('carina_shots_project_');
  addTearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });
  File('${root.path}/pubspec.yaml').writeAsStringSync('''
name: demo
version: 1.2.0+3

dev_dependencies:
  flutter_test:
    sdk: flutter
${withCarinaShots ? '  carina_shots: ^0.1.0\n' : ''}''');
  File('${root.path}/carina.yaml').writeAsStringSync('''
app:
  name: demo
  description: A demo app.
  version: $version
  display_name: Demo
  bundle_id: dev.example.demo
  application_id: dev.example.demo
  channel_prefix: dev.example.demo
  user_agent: Demo/1.2.0
  support_email: support@example.com
  homepage: https://example.com
  organization: Example
  display_names: {}
  previous_names: []

platforms: [ios, android]

icons:
  ios: true
  android: "launcher_icon"
  image_path: "assets/logo.png"

splash:
  color: "#FFFFFF"
  image: assets/logo.png

subsystems:
  collection: true
''');
  Directory(
    '${root.path}/integration_test/store_assets/fixtures',
  ).createSync(recursive: true);
  File(
    '${root.path}/integration_test/store_assets/fixtures/demo.json',
  ).writeAsStringSync('{}');
  File(
    '${root.path}/integration_test/store_assets/shots.json',
  ).writeAsStringSync(contract);
  if (seedTest) {
    File('${root.path}/$shotSeedEntrypoint')
      ..createSync(recursive: true)
      ..writeAsStringSync('void main() {}\n');
  }
  if (flavors.isNotEmpty) {
    File('${root.path}/android/app/build.gradle.kts')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
android {
    flavorDimensions += "fixtures"

    productFlavors {
${flavors.map((f) => '        create("$f") {\n            dimension = "fixtures"\n        }').join('\n')}
    }
}
''');
    File('${root.path}/ios/Runner.xcodeproj/project.pbxproj')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        [
          for (final flavor in flavors)
            for (final mode in ['Debug', 'Release', 'Profile'])
              '\t\t\tname = "$mode-$flavor";',
        ].join('\n'),
      );
  }
  return root.path;
}

/// A host that answers every tool `carina shots` runs.
///
/// `flutter drive` behaves like a passing capture: it writes the PNGs the
/// contract expects into the build root and leaves the report behind.
/// [missing] names `profile/shot` pairs it does not photograph, and
/// [driveFails] the profiles whose drive exits non-zero — which still writes
/// what it photographed, because a drive dies after some shots, not before
/// all of them. [devices] is what the scan reports.
ShotsHost shotsHost({
  required String root,
  Set<String> missing = const {},
  Set<String> driveFails = const {},
  List<StubDevice> devices = shotsDevices,
}) => (
  run: RecordingProcessRunner((call) {
    if (call.arguments.contains('get_app_container')) {
      return ProcessResult(1, 0, '$root/container\n', '');
    }
    if (call.arguments.first != 'drive') return ProcessResult(1, 0, '', '');

    final profile = _define(call.arguments, 'CARINA_SHOT_DEVICE');
    final locales = _define(call.arguments, 'CARINA_SHOT_LOCALES').split(',');
    final shots = <String>[];
    for (final locale in locales) {
      for (final shot in _shotsFor(profile)) {
        if (missing.contains('$profile/$shot')) continue;
        File('$root/build/carina_shots/$locale/$profile/$shot.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync([137, 80, 78, 71]);
        shots.add('$locale/$profile/$shot');
      }
    }
    File(
        '${call.environment!['FLUTTER_TEST_OUTPUTS_DIR']}'
        '/integration_response_data.json',
      )
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'carina_shots': {
            'device': profile,
            'locales': locales,
            'shots': shots,
          },
        }),
      );
    return ProcessResult(1, driveFails.contains(profile) ? 1 : 0, '', 'boom');
  }),
  start: integrationHost(
    devices: devices,
    simulators: {
      for (final device in devices)
        if (device.platform.startsWith('ios')) device.id: 'Booted',
    },
  ),
);

/// Runs `carina shots` in process, with [host] standing in for every tool.
Future<({int code, String out})> runShots(
  List<String> args,
  ShotsHost host,
) async {
  final printed = StringBuffer();
  final runner = CommandRunner<int>('carina', 'test runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(ShotsCommand(run: host.run.call, start: host.start.call));
  final code = await runZoned(
    () => runner.run(args),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );
  return (code: code ?? 0, out: printed.toString());
}

List<String> _shotsFor(String profile) =>
    profile == 'iphone' ? ['S01', 'S02'] : ['S01'];

String _define(List<String> arguments, String name) => arguments
    .firstWhere((argument) => argument.startsWith('--dart-define=$name='))
    .split('=')
    .last;
