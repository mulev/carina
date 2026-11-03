import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../generate/generated_config_file.dart';
import '../schema/carina_yaml.dart';
import '../sync/identity_sync.dart';
import 'app_variables.dart';
import 'carina_app_bundle.dart';
import 'flutter_toolchain.dart';

/// Binds `carina new`'s argv to one generation run.
///
/// Generation is four steps in this order: `flutter create` for the platform
/// projects Flutter owns, the brick rendered over the top — which is why it
/// overwrites — then the identity and generated-config writes that leave the
/// tree consistent with its own `carina.yaml`, and finally the toolchain pass
/// that leaves it resolved and formatted, because the generated app's first
/// validator row is a format check.
///
/// The command owns the state it leaves behind: the app it hands back passes
/// `carina doctor` and `./validate run phase-exit` with no further step.
class NewCommand extends Command<int> {
  /// Registers the option surface. [toolchain] is injectable so a suite can
  /// drive the command without a Flutter SDK.
  NewCommand({FlutterToolchain toolchain = const FlutterToolchain()})
    : _toolchain = toolchain {
    AppVariables.declare(argParser);
  }

  /// The files the brick renders over `flutter create`'s own output.
  static const _executables = [
    'validate',
    'scripts/run_all_tests.sh',
    'scripts/build_number.sh',
    'scripts/run_integration_tests.sh',
    'scripts/selftest_integration_runner.sh',
  ];

  final FlutterToolchain _toolchain;

  @override
  String get name => 'new';

  @override
  String get description =>
      'Scaffold a new carina app, with opt-in subsystems.';

  @override
  String get invocation => 'carina new <app_name> [options]';

  @override
  Future<int> run() async {
    final AppVariables variables;
    try {
      variables = AppVariables.fromArgs(argResults!);
    } on InvalidAppInput catch (error) {
      print('  ✗ $error');
      return 2;
    }

    final root = globalResults!['root']! as String;
    final app = TargetApp.at(p.join(root, variables.appName));
    try {
      await _toolchain.create(variables, root);
      final generator = await MasonGenerator.fromBundle(carinaAppBundle);
      final files = await generator.generate(
        DirectoryGeneratorTarget(Directory(app.root)),
        vars: variables.toMap(),
        fileConflictResolution: FileConflictResolution.overwrite,
      );
      // A bundle carries no file mode, and an app whose ./validate is not
      // runnable fails at its first command.
      await _restoreExecutableBits(app.root);
      // `flutter create` leaves a widget test for the counter app it wrote;
      // the brick replaced that app, so the test no longer compiles.
      final placeholder = File(p.join(app.root, 'test', 'widget_test.dart'));
      if (placeholder.existsSync()) placeholder.deleteSync();
      // `flutter create --org` derives an identifier carina.yaml's reverse-DNS
      // rule rejects for an underscored name, so the native projects are
      // written from carina.yaml rather than left to drift on day one.
      _syncIdentity(app);
      // The brick writes carina.yaml; nothing else writes lib/carina.g.dart,
      // and `carina doctor`'s first check is that the file exists. Leaving it
      // to the developer meant every freshly generated app failed its own
      // doctor, so `carina new` emits it here — before format, which the
      // generated file is then held to like any other source.
      writeGeneratedConfig(app);
      await _toolchain.pubGet(app.root);
      await _toolchain.format(app.root);
      print(
        'Created ${variables.appName}: ${files.length} files from the '
        'carina_app brick, on top of flutter create.',
      );
      print('  cd ${variables.appName} && ./validate run phase-exit');
      return 0;
    } on ToolchainFailure catch (error) {
      print('  ✗ $error');
      return error.exitCode;
    }
  }

  Future<void> _restoreExecutableBits(String appRoot) async {
    final present = [
      for (final relative in _executables)
        if (File(p.join(appRoot, relative)).existsSync()) relative,
    ];
    await Process.run('chmod', ['+x', ...present], workingDirectory: appRoot);
  }

  void _syncIdentity(TargetApp app) {
    final config = CarinaYaml.parse(
      File(app.carinaYaml).readAsStringSync(),
      path: app.carinaYaml,
    );
    IdentitySync(app, config).run(staleCheck: false);
  }
}
