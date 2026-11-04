import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import '../toolchain/supported_toolchain.dart';
import 'file_edit.dart';
import 'sync_report.dart';
import 'sync_target.dart';

/// Writes the Flutter toolchain carina supports into the files that name one.
///
/// Not a platform: every app built on carina runs on a Flutter SDK, so this
/// writer is never gated on `platforms:` and never skipped. The pubspec's
/// `environment:` block is its data too, but it travels as
/// [setToolchainEnvironment] into `PubspecTarget`'s edit rather than as a
/// second change to a file another writer is already rewriting.
class ToolchainTarget implements SyncTarget {
  /// The writer `carina sync` always runs.
  const ToolchainTarget();

  @override
  String get id => 'toolchain';

  @override
  bool isPresent(TargetApp app) => true;

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) => [
    ?_fvmrc(app).change,
    for (final workflow in app.workflowFiles) ?_workflow(workflow).change,
  ];
}

/// The file fvm reads, and the only place the version literal lives.
///
/// Written byte-for-byte as `fvm use` writes it — two-space JSON, trailing
/// newline — so a developer running fvm by hand afterwards produces no diff.
FileEdit _fvmrc(TargetApp app) =>
    FileEdit(app.fvmrc, createIfAbsent: true)..set('flutter', (source) {
      const after = '{\n  "flutter": "${SupportedToolchain.flutter}"\n}\n';
      return source == after ? null : after;
    });

/// Sets `environment.sdk` and `environment.flutter` to what carina supports.
///
/// Public because `pubspec.yaml` belongs to `PubspecTarget`: one writer per
/// file is what keeps two changes from racing over the same bytes.
///
/// Each key is compared before it is written. `YamlEditor.update` re-renders
/// the node it touches, so updating a key that already holds the right value
/// can still move a quote and make the next sync non-empty.
String? setToolchainEnvironment(String source) {
  final editor = YamlEditor(source);
  final current = (loadYaml(source) as YamlMap?)?['environment'];
  if (current is! YamlMap) {
    // An app with no environment block at all gains one whole.
    // `update` creates a missing top-level key but not a missing parent.
    editor.update(
      ['environment'],
      {
        'sdk': SupportedToolchain.dartSdk,
        'flutter': SupportedToolchain.flutterConstraint,
      },
    );
  } else {
    if (current['sdk'] != SupportedToolchain.dartSdk) {
      editor.update(['environment', 'sdk'], SupportedToolchain.dartSdk);
    }
    if (current['flutter'] != SupportedToolchain.flutterConstraint) {
      editor.update([
        'environment',
        'flutter',
      ], SupportedToolchain.flutterConstraint);
    }
  }
  final result = editor.toString();
  return result == source ? null : result;
}

/// Points every `subosito/flutter-action` step at `.fvmrc`.
///
/// Walks `jobs → <job> → steps → <i> → with`, which is where GitHub puts them;
/// a composite action under `.github/actions/` has no `jobs:` key and is left
/// alone, as is a file that does not parse — a workflow GitHub itself rejects
/// is not sync's to repair.
///
/// The shape is normalized once and the version never is: a step that names
/// `flutter-version-file` cannot go stale, while a step naming a version is a
/// second copy of the pin. `channel:` goes with the literal, because the
/// action takes the version from the file and a leftover channel is a second
/// opinion about which SDK to install.
FileEdit _workflow(String path) =>
    FileEdit(path)..set('flutter-version-file', (source) {
      final YamlNode document;
      try {
        document = loadYamlNode(source);
      } on YamlException {
        return null;
      }
      if (document is! YamlMap) return null;
      final jobs = document['jobs'];
      if (jobs is! YamlMap) return null;

      final editor = YamlEditor(source);
      for (final job in jobs.keys) {
        final steps = (jobs[job] as YamlMap?)?['steps'];
        if (steps is! YamlList) continue;
        for (var index = 0; index < steps.length; index++) {
          final step = steps[index];
          if (step is! YamlMap) continue;
          final uses = step['uses'];
          if (uses is! String || !uses.startsWith(_flutterAction)) continue;

          final with_ = <Object>['jobs', job as Object, 'steps', index, 'with'];
          final inputs = step['with'];
          if (inputs is! YamlMap) {
            editor.update(with_, {'flutter-version-file': _versionFile});
            continue;
          }
          // Each key is compared before it is touched: `update` re-renders the
          // node it writes, so setting one that already holds the right value
          // can move a quote and make the next sync non-empty.
          if (inputs['flutter-version-file'] != _versionFile) {
            editor.update([...with_, 'flutter-version-file'], _versionFile);
          }
          // The copies that go stale. Removed, not rewritten.
          for (final stale in const ['flutter-version', 'channel']) {
            if (inputs.containsKey(stale)) editor.remove([...with_, stale]);
          }
        }
      }
      final result = editor.toString();
      return result == source ? null : result;
    });

const _flutterAction = 'subosito/flutter-action';
const _versionFile = '.fvmrc';
