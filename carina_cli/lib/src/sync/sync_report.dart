import 'package:path/path.dart' as p;

/// One file sync rewrites, or one thing it reports without writing.
///
/// A change carries the whole file rather than a diff, because the writer that
/// produced it already holds both versions and the run needs the bytes to
/// decide whether writing is necessary at all.
class SyncChange {
  /// Records that [path] goes from [before] to [after].
  const SyncChange.write(
    this.path, {
    required this.before,
    required this.after,
    required this.summary,
    this.executable = false,
  });

  /// Records something sync found at [path] and does not write.
  const SyncChange.note(this.path, this.summary)
    : before = '',
      after = '',
      executable = false;

  /// The absolute path of the file this change is about.
  final String path;

  /// The file's current contents.
  final String before;

  /// What sync would put there.
  final String after;

  /// The keys this change moves, or why nothing moved.
  final String summary;

  /// Whether the file must be left runnable once the bytes land.
  ///
  /// Nothing in a file's contents says so, and a `./validate` that is not
  /// executable fails at the app's first command.
  final bool executable;

  /// Whether performing this change would alter the file.
  bool get isWrite => before != after;
}

/// Why an artifact still carries an identity the app has left behind.
enum StaleKind {
  /// A file whose basename embeds a project identifier that is not `app.name`.
  orphanFile,

  /// A reverse-DNS identifier or a previous name still present in a file.
  leftoverToken,

  /// A Kotlin source directory whose package path is not the application id.
  orphanSourceDir,
}

/// One leftover sync reports and never changes.
class StaleArtifact {
  /// Describes the artifact at [path], relative to the app root.
  const StaleArtifact(
    this.kind,
    this.path, {
    required this.detail,
    required this.fix,
  });

  /// Which detector found it.
  final StaleKind kind;

  /// Where it is, relative to the app root.
  final String path;

  /// What was found.
  final String detail;

  /// What a developer does about it.
  final String fix;
}

/// The outcome of one sync run.
class SyncReport {
  /// Holds the changes, the undeclared platforms and the leftovers of one run.
  const SyncReport({
    required this.root,
    required this.changes,
    required this.skipped,
    required this.stale,
    this.dryRun = false,
  });

  /// The app root every path is rendered against.
  final String root;

  /// Every change the run computed, in target order.
  final List<SyncChange> changes;

  /// The platform ids present on disk that `carina.yaml` does not declare.
  final List<String> skipped;

  /// The leftovers the run reports and does not touch.
  final List<StaleArtifact> stale;

  /// Whether the run was asked to report without writing.
  final bool dryRun;

  /// Whether any file's bytes changed, or would have in a dry run.
  bool get wroteAnything => changes.any((change) => change.isWrite);

  /// 1 when a dry run found drift, 0 otherwise.
  ///
  /// Stale artifacts never raise it: they are a developer's decision, not a
  /// failure, and a CI job gating on drift would never go green.
  int get exitCode => dryRun && wroteAnything ? 1 : 0;

  /// The run, as a developer reads it.
  String render() {
    final lines = <String>[];
    for (final path in {for (final change in changes) change.path}) {
      lines.add(p.relative(path, from: root));
      for (final change in changes.where((change) => change.path == path)) {
        lines.add('  ${change.summary}');
      }
    }
    if (lines.isEmpty) lines.add('already in sync');
    if (skipped.isNotEmpty) {
      lines
        ..add('')
        ..add('skipped, not in platforms: ${skipped.join(', ')}');
    }
    if (stale.isNotEmpty) {
      lines
        ..add('')
        ..add('stale, sync reports these and changes none:');
      for (final artifact in stale) {
        lines
          ..add('  ${artifact.path} — ${artifact.detail}')
          ..add('      fix: ${artifact.fix}');
      }
    }
    return lines.join('\n');
  }
}
