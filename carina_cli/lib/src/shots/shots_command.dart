import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../doctor/target_app.dart';
import '../new/flutter_toolchain.dart';
import '../schema/carina_yaml.dart';
import 'shot_delivery.dart';
import 'shot_device_scan.dart';
import 'shot_drive.dart';
import 'shot_fixture_staging.dart';
import 'shot_status_bar.dart';

/// Captures one app's store assets, one profile at a time.
///
/// Per profile, in sequence: resolve the device, reset the app, stage the
/// fixtures, freeze the status bar, drive the capture, deliver the PNGs and
/// gate on what the contract expected. The status-bar restore runs from a
/// `finally`, so a failed drive never leaves a device frozen.
///
/// Profiles run one after another on purpose: two at once either corrupt a
/// shared platform build or hand one device the other profile's binary.
class ShotsCommand extends Command<int> {
  /// Registers the option surface. [run] is injectable so a suite can drive
  /// the whole command without a device.
  ShotsCommand({ProcessRunner run = Process.run}) : _run = run {
    argParser
      ..addOption(
        'locales',
        help: 'Output locale codes, comma-separated, or `all`.',
      )
      ..addOption(
        'shots',
        defaultsTo: '',
        help:
            'Capture only these shot ids. Default: every shot the contract '
            'lists for the profile.',
      )
      ..addMultiOption('profile', help: 'Capture only this profile.')
      ..addMultiOption(
        'device',
        help: 'Use this device for a profile, as key=id.',
      )
      ..addOption(
        'out',
        defaultsTo: 'build/store_assets',
        help: 'Root for the delivered assets, relative to --root.',
      )
      ..addOption(
        'contract',
        defaultsTo: 'integration_test/store_assets/shots.json',
        help: 'The shot contract.',
      )
      ..addOption(
        'fixtures',
        defaultsTo: 'integration_test/store_assets/fixtures',
        help: 'Directory staged onto the device.',
      );
  }

  final ProcessRunner _run;

  @override
  String get name => 'shots';

  @override
  String get description =>
      "Capture the app's store assets, one profile at a time.";

  @override
  String get invocation => 'carina shots --locales <list> [options]';

  @override
  Future<int> run() async {
    final root = globalResults!['root']! as String;
    final app = TargetApp.at(root);
    final locales = argResults!.option('locales') ?? '';
    if (locales.trim().isEmpty) {
      print('  ✗ --locales is required: name the locales this run captures.');
      return 2;
    }

    final contract = File(p.join(root, argResults!.option('contract')!));
    if (!contract.existsSync()) {
      print('  ✗ no shot contract at ${contract.path}.');
      return 2;
    }
    if (!_dependsOnCarinaShots(app)) {
      print(
        '  ✗ ${app.pubspec} has no carina_shots dev_dependency, so the '
        'capture entrypoint would not compile. Add it, then run this again.',
      );
      return 2;
    }

    final Map<String, ShotProfile> profiles;
    final Map<String, String> explicit;
    final Map<String, List<String>> expected;
    final CarinaYaml config;
    final String? fixtures;
    try {
      final source = contract.readAsStringSync();
      profiles = _selected(parseProfiles(source));
      explicit = _explicitDevices(profiles.keys.toSet());
      fixtures = _fixturesDir(root);
      expected = {
        for (final key in profiles.keys)
          key: expectedShots(
            source,
            profile: key,
            only: _ids(argResults!.option('shots')!),
          ),
      };
      config = CarinaYaml.parse(
        File(app.carinaYaml).readAsStringSync(),
        path: app.carinaYaml,
      );
    } on Object catch (error) {
      print('  ✗ $error');
      return 2;
    }
    for (final entry in expected.entries) {
      if (entry.value.isEmpty) {
        print('  ✗ ${entry.key}: the contract has no shot for it.');
        return 2;
      }
    }

    final scan = resolveProfiles(
      profiles,
      '${(await _run('flutter', ['devices', '--machine'], workingDirectory: root)).stdout}',
      explicit: explicit,
    );
    var failed = false;
    scan.unresolved.forEach((key, why) {
      print('  ✗ $key: $why');
      failed = true;
    });
    if (scan.resolved.isEmpty) {
      print(
        '  ✗ no profile has a device. Attach or boot one, or pass '
        '--device <profile>=<id>.',
      );
      return 1;
    }

    final out = p.isAbsolute(argResults!.option('out')!)
        ? argResults!.option('out')!
        : p.join(root, argResults!.option('out')!);
    for (final profile in scan.resolved) {
      final captured = await _capture(
        profile,
        app: app,
        config: config,
        contract: contract.path,
        fixtures: fixtures,
        locales: locales,
        expected: expected[profile.key]!,
        out: out,
      );
      failed = failed || !captured;
    }
    return failed ? 1 : 0;
  }

  /// One profile, end to end. Returns whether it delivered everything.
  Future<bool> _capture(
    ResolvedProfile profile, {
    required TargetApp app,
    required CarinaYaml config,
    required String contract,
    required String? fixtures,
    required String locales,
    required List<String> expected,
    required String out,
  }) async {
    final applicationId = profile.platform == 'ios'
        ? config.app.bundleId
        : config.app.applicationId;
    final buildRoot = p.join(app.root, 'build', 'carina_shots');
    final outputs = p.join(app.root, 'build', 'carina_shots_${profile.key}');
    // Everything left from an earlier run, so every file read below is this
    // run's: a stale PNG would otherwise pass the gate for a shot that failed.
    for (final locale
        in Directory(buildRoot).existsSync()
            ? Directory(buildRoot).listSync().whereType<Directory>()
            : <Directory>[]) {
      final stale = Directory(p.join(locale.path, profile.key));
      if (stale.existsSync()) stale.deleteSync(recursive: true);
    }
    if (Directory(outputs).existsSync()) {
      Directory(outputs).deleteSync(recursive: true);
    }
    Directory(outputs).createSync(recursive: true);

    await _reset(profile, applicationId);
    try {
      await stageShotFixtures(
        platform: profile.platform,
        deviceId: profile.deviceId,
        applicationId: applicationId,
        projectRoot: app.root,
        contractPath: contract,
        fixturesDir: fixtures,
        run: _run,
      );
      await freezeStatusBar(
        platform: profile.platform,
        udid: profile.deviceId,
        run: _run,
      );
    } on ToolchainFailure catch (error) {
      print('  ✗ ${profile.key}: $error');
      return false;
    }

    try {
      final report = await driveShotCapture(
        projectRoot: app.root,
        profile: profile.key,
        platform: profile.platform,
        deviceId: profile.deviceId,
        locales: locales,
        shots: argResults!.option('shots')!,
        outputsDir: outputs,
        run: _run,
      );
      final delivery = deliverShots(
        buildRoot: buildRoot,
        profile: profile.key,
        outRoot: out,
        version: config.app.version,
        locales: report.locales,
        expected: expected,
      );
      for (final gap in delivery.missing) {
        print('MISSING $gap');
      }
      print(
        '${profile.key}: copied ${delivery.copied} PNG(s) to '
        '$out/${config.app.version}',
      );
      return delivery.missing.isEmpty;
    } on ToolchainFailure catch (error) {
      print('  ✗ ${profile.key}: $error');
      return false;
    } finally {
      await restoreStatusBar(
        platform: profile.platform,
        udid: profile.deviceId,
        run: _run,
      );
    }
  }

  /// Puts the app back to a first install, so the staged fixtures are the
  /// only data on screen. A device that never had it is not an error.
  Future<void> _reset(ResolvedProfile profile, String applicationId) async =>
      profile.platform == 'ios'
      ? await _run('xcrun', [
          'simctl',
          'uninstall',
          profile.deviceId,
          applicationId,
        ])
      : await _run('adb', [
          '-s',
          profile.deviceId,
          'shell',
          'pm',
          'clear',
          applicationId,
        ]);

  /// The profiles this run captures, in the contract's declaration order.
  Map<String, ShotProfile> _selected(Map<String, ShotProfile> declared) {
    final wanted = argResults!.multiOption('profile');
    for (final key in wanted) {
      if (!declared.containsKey(key)) {
        throw ArgumentError.value(
          key,
          'profile',
          'the contract declares ${declared.keys.join(', ')}',
        );
      }
    }
    return {
      for (final entry in declared.entries)
        if (wanted.isEmpty || wanted.contains(entry.key))
          entry.key: entry.value,
    };
  }

  /// The `--device key=id` overrides, checked against the contract.
  Map<String, String> _explicitDevices(Set<String> known) {
    final explicit = <String, String>{};
    for (final pair in argResults!.multiOption('device')) {
      final split = pair.indexOf('=');
      if (split <= 0) {
        throw ArgumentError.value(pair, 'device', 'expected <profile>=<id>');
      }
      final key = pair.substring(0, split);
      if (!known.contains(key)) {
        throw ArgumentError.value(key, 'device', 'not a profile in this run');
      }
      explicit[key] = pair.substring(split + 1);
    }
    return explicit;
  }

  /// The fixture directory to stage, or null when the app stages none.
  ///
  /// A path the user named has to exist; the default is allowed to be absent,
  /// because an app whose demo data ships inside the build stages nothing.
  String? _fixturesDir(String root) {
    final directory = p.join(root, argResults!.option('fixtures')!);
    if (Directory(directory).existsSync()) return directory;
    if (argResults!.wasParsed('fixtures')) {
      throw ArgumentError.value(directory, 'fixtures', 'no such directory');
    }
    return null;
  }

  /// Whether the app can compile the capture entrypoint at all.
  bool _dependsOnCarinaShots(TargetApp app) {
    final pubspec = File(app.pubspec);
    if (!pubspec.existsSync()) return false;
    final development =
        (loadYaml(pubspec.readAsStringSync()) as YamlMap)['dev_dependencies'];
    return development is YamlMap && development.containsKey('carina_shots');
  }

  List<String> _ids(String raw) => [
    for (final id in raw.split(',').map((part) => part.trim()))
      if (id.isNotEmpty) id,
  ];
}
