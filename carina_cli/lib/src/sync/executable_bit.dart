import 'dart:io';

/// Marks [paths] runnable.
///
/// A mason bundle carries no file mode and neither does a `SyncChange`, so the
/// bit is restored after the bytes land. Called by the sync write loop and by
/// `carina new`, which render the same scripts.
void makeExecutable(Iterable<String> paths) {
  final targets = paths.toList();
  if (targets.isEmpty) return;
  Process.runSync('chmod', ['+x', ...targets]);
}
