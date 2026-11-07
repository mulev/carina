import 'dart:io';

import 'package:flutter/foundation.dart';

/// Opens `<directory>/<yyyyMMdd_HHmmss>.log` for the boot zone's `print`
/// mirror, creating [directory] when it does not exist.
///
/// Returns null when [directory] is empty — the usual case, since the path
/// comes from a `--dart-define` nobody sets in production — and null for any
/// failure: a debug convenience must never be the reason a launch fails.
IOSink? openDebugLogSink(String directory) {
  if (directory.isEmpty) return null;

  try {
    final folder = Directory(directory);
    if (!folder.existsSync()) folder.createSync(recursive: true);

    final now = DateTime.now();
    final stamp =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final file = File('$directory/$stamp.log');
    final sink = file.openWrite();
    debugPrint('[carina] debug log: ${file.path}');
    return sink;
  } on Object catch (error) {
    // Not a failure line. The mirror is a convenience, and the one place it
    // legitimately cannot open is a process that does not share the host's
    // filesystem — a phone or an emulator given a host path. Say that, and
    // say where the output actually is (`carina-fqv`).
    debugPrint(
      '[carina] no debug log mirror — cannot write $directory from here '
      '($error). The launching terminal has the whole session.',
    );
    return null;
  }
}
