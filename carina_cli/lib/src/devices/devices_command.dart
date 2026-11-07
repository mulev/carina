import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../new/flutter_toolchain.dart';
import '../proc/process_host.dart';
import '../schema/carina_yaml.dart';
import 'device.dart';
import 'device_picker.dart';
import 'device_scan.dart';
import 'emulator.dart';

/// How the listing names the tier [device] won its place in.
String _takenPhrase(Device device) => switch (deviceTier(device)) {
  'physical' => 'physical device',
  'running-virtual' => 'running virtual device',
  _ => 'stopped virtual device',
};

/// Lists the devices carina would run this app's suites on.
///
/// Answers one question — what would carina run on, and why — and changes
/// nothing while answering it: no simulator is booted and no AVD is started,
/// because a listing that boots a simulator is a listing nobody can run twice.
class DevicesCommand extends Command<int> {
  /// Registers the option surface. [starter] is injectable so a suite can
  /// drive the command with no device attached.
  DevicesCommand({this._starter = Process.start}) {
    argParser
      ..addOption(
        'platform',
        allowed: ['android', 'ios'],
        help:
            'List only this platform. Default: every platform the app '
            'declares.',
      )
      ..addFlag(
        'json',
        negatable: false,
        help: 'Emit the listing as JSON instead of prose.',
      );
  }

  final ProcessStarter _starter;

  @override
  String get name => 'devices';

  @override
  String get description =>
      'List the devices carina would run this app on, and which it would take.';

  @override
  Future<int> run() async {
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

    final declared = [
      for (final family in const ['android', 'ios'])
        if (config.platforms.contains(family)) family,
    ];
    final only = argResults!.option('platform');
    if (only != null && !declared.contains(only)) {
      final has = declared.isEmpty ? 'no mobile platform' : declared.join(', ');
      print('  ✗ carina.yaml declares $has — not $only.');
      return 2;
    }
    final wanted = only == null ? declared : [only];
    if (wanted.isEmpty) {
      print('  $root declares no mobile platform.');
      return 0;
    }

    final List<Device> found;
    try {
      found = await DeviceScan(starter: _starter).attached(appRoot: root);
    } on ToolchainFailure catch (error) {
      print('  ✗ $error');
      return 1;
    }
    final avds = wanted.contains('android')
        ? await EmulatorControl(starter: _starter).avdNames()
        : const <String>[];

    final listing = {
      for (final family in wanted)
        family: orderCandidates([
          for (final device in found)
            if (deviceFamily(device.targetPlatform) == family) device,
        ]),
    };
    if (argResults!.flag('json')) {
      print(_json(listing, avds));
    } else {
      _printListing(root, listing, avds);
    }
    return listing.values.any((devices) => devices.isEmpty) ? 1 : 0;
  }

  void _printListing(
    String root,
    Map<String, List<Device>> listing,
    List<String> avds,
  ) {
    print('Carina devices — $root');
    listing.forEach((family, devices) {
      if (devices.isEmpty) {
        print('  $family — none attached');
        print(
          '    ✗ no device for $family. Attach one, or start a virtual '
          'device.',
        );
        return;
      }
      print('  $family — ${devices.length} attached');
      print(
        '    → ${describeDevice(devices.first)}'
        '   taken: ${_takenPhrase(devices.first)}',
      );
      for (final device in devices.skip(1)) {
        print('      ${describeDevice(device)}');
      }
    });
    if (avds.isNotEmpty) {
      print(
        '  AVDs — start one with --android-device <name>: ${avds.join(', ')}',
      );
    }
  }

  String _json(Map<String, List<Device>> listing, List<String> avds) =>
      const JsonEncoder.withIndent('  ').convert({
        for (final entry in listing.entries)
          entry.key: {
            'taken': entry.value.isEmpty ? null : entry.value.first.id,
            'devices': [
              for (final device in entry.value)
                {
                  'id': device.id,
                  'name': device.name,
                  'targetPlatform': device.targetPlatform,
                  'virtual': device.isVirtual,
                  'running': device.isRunning,
                  'tier': deviceTier(device),
                },
            ],
          },
        'avds': avds,
      });
}
