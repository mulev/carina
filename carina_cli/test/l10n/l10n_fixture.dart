import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/l10n_update_command.dart';
import 'package:path/path.dart' as p;

import '../helpers/sample_app.dart';

/// Writes [data] the way the pipeline does: two-space indent, trailing
/// newline, non-ASCII left alone.
void writeArb(String path, Map<String, dynamic> data) => File(path)
  ..createSync(recursive: true)
  ..writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(data)}\n');

/// Writes [payload] as JSON inside [app] and returns its path.
///
/// The app root is a temp copy with a tear-down, so the payload needs no
/// cleanup of its own.
String writePayload(TargetApp app, Object payload) {
  final path = p.join(app.root, 'payload.json');
  File(path).writeAsStringSync(jsonEncode(payload));
  return path;
}

/// Gives [app] an `l10n.yaml` and an empty ARB directory.
TargetApp withL10nConfig(TargetApp app, {String prefix = 'app_'}) {
  File(p.join(app.root, 'l10n.yaml')).writeAsStringSync(
    'arb-dir: lib/l10n\n'
    'template-arb-file: ${prefix}en.arb\n'
    'output-localization-file: ${prefix}localizations.dart\n',
  );
  final dir = Directory(p.join(app.root, 'lib', 'l10n'));
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
  return app;
}

/// A sample app carrying `app_en.arb`, `app_de.arb` and `app_fr.arb`.
TargetApp appWithArbs() {
  final app = withL10nConfig(copySampleApp());
  final dir = p.join(app.root, 'lib', 'l10n');
  writeArb(p.join(dir, 'app_en.arb'), {
    '@@locale': 'en',
    'commonRetry': 'Retry',
  });
  writeArb(p.join(dir, 'app_de.arb'), {
    '@@locale': 'de',
    'commonRetry': 'Erneut versuchen',
  });
  writeArb(p.join(dir, 'app_fr.arb'), {
    '@@locale': 'fr',
    'commonRetry': 'Réessayer',
  });
  return app;
}

/// Runs `l10n update` with [payload] standing in for the process's stdin.
///
/// `runCarina` builds its own `CarinaCommandRunner`, so there is no seam to
/// inject through; this registers the subcommand on a throwaway runner that
/// carries the same global `--root`.
Future<({int code, String out})> runUpdateWithStdin(
  List<String> args,
  String payload,
) async {
  final printed = StringBuffer();
  final runner = CommandRunner<int>('carina', 'test harness')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(L10nUpdateCommand(readStdin: () => payload));
  final code = await runZoned(
    () => runner.run(args),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );
  return (code: code ?? 0, out: printed.toString());
}
