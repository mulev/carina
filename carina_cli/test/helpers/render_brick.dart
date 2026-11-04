import 'dart:io';

import 'package:args/args.dart';
import 'package:carina_cli/src/new/app_options.dart';
import 'package:carina_cli/src/new/app_variables.dart';
import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// The brick source tree, resolved from the package root the suite runs in.
final Directory brickDirectory = Directory(
  p.join(Directory.current.path, '.bricks', 'carina_app'),
);

/// The `carina.yaml` subsystem key each `carina new` flag declares.
const _subsystemKeys = {
  'monetization': 'monetization',
  'guidance': 'guidance',
  'catalog': 'catalog',
  'viewer': 'viewer',
  'store': 'items',
  'debug_overlay': 'debug',
};

/// The subsystem key [flag] writes into the generated `carina.yaml`.
String subsystemName(String flag) => _subsystemKeys[flag]!;

/// Renders the brick for [argv] into a fresh temporary directory.
Future<Directory> renderBrick(List<String> argv) async {
  final parser = ArgParser();
  declareAppOptions(parser);
  final variables = AppVariables.fromArgs(parser.parse(argv));
  final target = Directory.systemTemp.createTempSync('carina_brick_');
  addTearDown(() {
    if (target.existsSync()) target.deleteSync(recursive: true);
  });
  final generator = await MasonGenerator.fromBrick(
    Brick.path(brickDirectory.path),
  );
  await generator.generate(
    DirectoryGeneratorTarget(target),
    vars: variables.toMap(),
    fileConflictResolution: FileConflictResolution.overwrite,
  );
  return target;
}

/// Every file under [root], as POSIX paths relative to it, sorted.
List<String> filesIn(Directory root) =>
    root
        .listSync(recursive: true)
        .whereType<File>()
        .map(
          (file) =>
              p.posix.joinAll(p.split(p.relative(file.path, from: root.path))),
        )
        .toList()
      ..sort();

/// The variable names `brick.yaml` declares.
List<String> declaredBrickVariables() {
  final brickYaml =
      loadYaml(
            File(p.join(brickDirectory.path, 'brick.yaml')).readAsStringSync(),
          )
          as YamlMap;
  return (brickYaml['vars'] as YamlMap).keys.cast<String>().toList();
}
