import 'dart:io';

import 'sync_report.dart';

/// Accumulates the keyed rewrites one file receives during a sync run.
///
/// Every writer does the same three things to a file — read it once, apply the
/// rewrites whose value actually moves, emit one change naming the keys that
/// did — and holding that here is what keeps "write only when the bytes
/// differ" from being restated once per platform.
class FileEdit {
  /// Opens [path] for editing.
  ///
  /// A file that is not there yields no change, so a writer pointed at a
  /// project directory that was never created cannot conjure one. Pass
  /// [createIfAbsent] for the two files sync may create: the `.fvmrc` an app
  /// has never pinned, and the `InfoPlist.strings` of an `.lproj` directory
  /// the app already has.
  FileEdit(this.path, {bool createIfAbsent = false})
    : _before = File(path).existsSync()
          ? File(path).readAsStringSync()
          : (createIfAbsent ? '' : null) {
    _after = _before;
  }

  /// The file this edit is about.
  final String path;

  final String? _before;
  final _keys = <String>[];
  String? _after;

  /// Applies [rewrite], recording [key] when it returns new contents.
  void set(String key, String? Function(String source) rewrite) {
    final source = _after;
    if (source == null) return;
    final rewritten = rewrite(source);
    if (rewritten == null) return;
    _after = rewritten;
    _keys.add(key);
  }

  /// The change this file needs, or `null` when nothing moved.
  SyncChange? get change => _keys.isEmpty
      ? null
      : SyncChange.write(
          path,
          before: _before!,
          after: _after!,
          summary: _keys.join(', '),
        );
}
