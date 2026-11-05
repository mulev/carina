import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../generate/generated_config_file.dart';
import '../schema/carina_yaml.dart';
import '../sync/executable_bit.dart';
import '../sync/identity_sync.dart';
import '../sync/test_rig_target.dart';
import '../sync/test_rig_templates.dart';
import '../toolchain/supported_toolchain.dart';
import 'app_variables.dart';
import 'carina_app_bundle.dart';
import 'flutter_toolchain.dart';

/// Binds `carina new`'s argv to one generation run.
///
/// Generation is five steps in this order: the pin materialized — `.fvmrc`
/// written and `fvm install` run, so every Flutter command below resolves
/// through `<app>/.fvm/flutter_sdk` rather than through the generating
/// shell's SDK — then `flutter create` for the platform projects Flutter
/// owns, the brick rendered over the top — which is why it overwrites — then
/// `flutter pub get`, which resolves the app and writes the `ios/Podfile`
/// Flutter injects for an app with plugins, and finally the identity,
/// generated-config and format passes that leave the tree consistent with
/// its own `carina.yaml`. Sync runs after pub get because a file that does
/// not exist yet cannot be written into: the Podfile's flavored build
/// configurations are carina's to map, and a sync that ran first left every
/// generated app one `carina sync` short of clean.
///
/// The command owns the state it leaves behind: the app it hands back passes
/// `carina doctor` and `./validate run phase-exit` with no further step.
class NewCommand extends Command<int> {
  /// Registers the option surface. [toolchain] is injectable so a suite can
  /// drive the command without a Flutter SDK.
  NewCommand({this._toolchain = const FlutterToolchain()}) {
    declareAppOptions(argParser);
  }

  /// The rendered files a shell has to be able to execute.
  static final _executables = [
    for (final paths in testRigFacets.values)
      for (final path in paths)
        if (executableTestRigFile(path)) path,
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
      // Every Flutter command below resolves through
      // `<app>/.fvm/flutter_sdk`, and fvm reads `.fvmrc` to know what to
      // link — so the pin is written and materialized before the first of
      // them runs. The brick renders the same bytes a moment later.
      Directory(app.root).createSync(recursive: true);
      File(app.fvmrc).writeAsStringSync(SupportedToolchain.fvmrcBody);
      final unlinked = await _toolchain.fvmInstall(app.root);
      if (unlinked != null) {
        print(
          '  ! fvm did not link Flutter ${SupportedToolchain.flutter}: '
          '$unlinked\n'
          '    The app will build with the Flutter on your PATH. '
          'Run `cd ${variables.appName} && fvm install` to pin it.',
        );
      }
      await _toolchain.create(variables, root);
      final generator = await MasonGenerator.fromBundle(carinaAppBundle);
      final files = await generator.generate(
        DirectoryGeneratorTarget(Directory(app.root)),
        vars: variables.toMap(),
        fileConflictResolution: FileConflictResolution.overwrite,
      );
      // A bundle carries no file mode, and an app whose ./validate is not
      // runnable fails at its first command.
      makeExecutable([
        for (final relative in _executables)
          if (File(app.testRigFile(relative)).existsSync())
            app.testRigFile(relative),
      ]);
      // `flutter create` leaves a widget test for the counter app it wrote;
      // the brick replaced that app, so the test no longer compiles.
      final placeholder = File(p.join(app.root, 'test', 'widget_test.dart'));
      if (placeholder.existsSync()) placeholder.deleteSync();
      await _toolchain.pubGet(app.root);
      // `flutter create --org` derives an identifier carina.yaml's reverse-DNS
      // rule rejects for an underscored name, so the native projects are
      // written from carina.yaml rather than left to drift on day one.
      await _syncIdentity(app);
      // The brick writes carina.yaml; nothing else writes lib/carina.g.dart,
      // and `carina doctor`'s first check is that the file exists. Leaving it
      // to the developer meant every freshly generated app failed its own
      // doctor, so `carina new` emits it here — before format, which the
      // generated file is then held to like any other source.
      writeGeneratedConfig(app);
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

  Future<void> _syncIdentity(TargetApp app) async {
    final config = CarinaYaml.parse(
      File(app.carinaYaml).readAsStringSync(),
      path: app.carinaYaml,
    );
    IdentitySync(
      app,
      config,
      testRigTarget: await TestRigTarget.render(config),
    ).run(staleCheck: false);
  }
}
