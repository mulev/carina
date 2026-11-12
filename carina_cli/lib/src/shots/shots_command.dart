import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../devices/device.dart';
import '../devices/device_picker.dart';
import '../devices/device_scan.dart';
import '../doctor/target_app.dart';
import '../new/flutter_toolchain.dart';
import '../proc/deadline_runner.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../schema/carina_yaml.dart';
import '../schema/shots_config.dart';
import '../sync/fixture_flavors.dart';
import 'shot_delivery.dart';
import 'shot_device_scan.dart';
import 'shot_dispatch.dart';
import 'shot_flavor.dart';
import 'shot_profile_capture.dart';
import 'shot_status_bar.dart';

/// Captures one app's store assets, profile by profile.
///
/// Reads the contract, resolves a device and a flavor per profile, and hands
/// each one to [captureShotProfile].
///
/// Profiles run one after another by default. `--parallel` forks one branch
/// per *platform*, never per profile: two profiles on one platform build the
/// same target, so running them at once either corrupts the build or hands
/// one device the other profile's binary.
class ShotsCommand extends Command<int> {
  /// Registers the option surface.
  ///
  /// [run] is the seam every tool a capture spawns goes through, and [start]
  /// the streaming one the device scan needs; both are injectable so a suite
  /// can drive the whole command without a device. A suite that injects them
  /// owns this process, so no real signal handler is installed — one here
  /// would take the Ctrl-C away from the test runner
  /// (`testing/all_command.dart:37-41`).
  ShotsCommand({ProcessRunner? run, ProcessStarter? start})
    // Default spawns go through the deadline runner, never bare
    // `Process.run`: a capture is a build plus a device drive, and without a
    // deadline a wedged one runs until a human notices — measured once at
    // over two hours, with an orphan left behind. An injected `run` is a
    // suite's fake and is left exactly as given.
    : _run = run ?? deadlineRunner(starter: start ?? Process.start),
      _start = start ?? Process.start,
      _signals = start == null ? null : const <Stream<ProcessSignal>>[] {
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
      )
      ..addOption(
        'flavor',
        help:
            "Build this flavor. Default: the app's own `$storeFlavor` when "
            'it declares product flavors, and none when it does not.',
      )
      ..addFlag(
        'parallel',
        negatable: false,
        help:
            'Capture the resolved platforms concurrently. Profiles that share '
            'a platform still run one after another.',
      )
      ..addFlag(
        'seed-test',
        negatable: false,
        help:
            "Stage the fixtures, then run the app's own seed test "
            '(`shots.seed_entrypoint`) on each resolved device instead of '
            'capturing. Writes no PNG.',
      );
  }

  final ProcessRunner _run;
  final ProcessStarter _start;
  final List<Stream<ProcessSignal>>? _signals;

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
    final seed = argResults!.flag('seed-test');
    final locales = argResults!.option('locales') ?? '';
    // A seed run photographs nothing, so it has no locales to sweep
    // (`fablum/scripts/capture_web_screenshots.sh:91-92`).
    if (!seed && locales.trim().isEmpty) {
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
    final Map<String, String?> flavors;
    try {
      final source = contract.readAsStringSync();
      config = CarinaYaml.parse(
        File(app.carinaYaml).readAsStringSync(),
        path: app.carinaYaml,
      );
      // The hardware is the host's answer, so it is read from the app's own
      // config and never from the contract: that file says which shots exist
      // and which profile key each belongs to, and the website mirrors it.
      if (config.shots.profiles.isEmpty) {
        print(
          '  ✗ ${app.carinaYaml} declares no shot profile. Add a `shots:` '
          'block naming the platform and the device each profile is '
          'captured on.',
        );
        return 2;
      }
      profiles = _selected(config.shots.profiles);
      explicit = _explicitDevices(profiles.keys.toSet());
      fixtures = _fixturesDir(root);
      flavors = shotFlavors(app, {
        for (final profile in profiles.values) profile.platform,
      }, override: argResults!.option('flavor'));
      expected = {
        for (final key in profiles.keys)
          key: expectedShots(
            source,
            profile: key,
            only: _ids(argResults!.option('shots')!),
          ),
      };
    } on Object catch (error) {
      print('  ✗ $error');
      return 2;
    }
    if (seed) {
      final seedTest = File(p.join(root, config.shots.seedEntrypoint));
      if (!seedTest.existsSync()) {
        print(
          '  ✗ no seed test at ${seedTest.path}. A seed run runs the app\'s '
          'own ${config.shots.seedEntrypoint}; write it, then run this again.',
        );
        return 2;
      }
    }
    // A seed run captures nothing, so a profile with no shot is not its
    // problem (`capture_web_screenshots.sh:416-424`).
    if (!seed) {
      for (final entry in expected.entries) {
        if (entry.value.isEmpty) {
          print('  ✗ ${entry.key}: the contract has no shot for it.');
          return 2;
        }
      }
    }

    final List<Device> attached;
    try {
      attached = await DeviceScan(starter: _start).attached(appRoot: root);
    } on ToolchainFailure catch (error) {
      // An unreadable device list is an environment failure, never an empty
      // one.
      print('  ✗ $error');
      return 1;
    }
    final scan = resolveProfiles(
      profiles,
      attached,
      explicit: explicit,
      choose: hasTty()
          ? (key, matches) => pickDevice(matches, interactive: true)
          : null,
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
    final log = RunLog.create(appRoot: root, kind: 'shots');
    print('Logs: ${log.directory.path}');
    final frozen = <ResolvedProfile>[];
    final handlers = restoreStatusBarsOnSignal(
      frozen,
      run: _run,
      signals: _signals,
    );
    try {
      final passed = await dispatchShotProfiles(
        scan.resolved,
        parallel: argResults!.flag('parallel'),
        log: log,
        capture: (profile) => seed
            ? runShotSeedTest(
                profile,
                app: app,
                config: config,
                contract: contract.path,
                fixtures: fixtures,
                flavor: flavors[profile.platform],
                locales: locales,
                shots: argResults!.option('shots')!,
                run: _run,
              )
            : captureShotProfile(
                profile,
                app: app,
                config: config,
                contract: contract.path,
                fixtures: fixtures,
                flavor: flavors[profile.platform],
                locales: locales,
                shots: argResults!.option('shots')!,
                expected: expected[profile.key]!,
                out: out,
                run: _run,
                frozen: frozen,
              ),
      );
      return failed || !passed ? 1 : 0;
    } finally {
      // The port of the shell's `trap restore_status_bars EXIT`
      // (`capture_web_screenshots.sh:160`): whatever is still frozen when
      // this command returns gets restored, by any path. The per-profile
      // `finally` inside captureShotProfile covers the usual case; this
      // covers the ones it never reaches, and the shell had both.
      if (!await restoreFrozenStatusBars(frozen, run: _run)) {
        print('  ! a status bar could not be restored; see the lines above.');
      }

      // Not optional: a live `ProcessSignal.watch()` subscription holds the
      // event loop open, and `carina shots` would print its summary and hang.
      for (final handler in handlers) {
        await handler.cancel();
      }
    }
  }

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
