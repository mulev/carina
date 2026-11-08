import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../new/flutter_toolchain.dart';
import 'process_host.dart';

/// The longest a single captured command may run before it is killed.
///
/// Measured on fablum: a cold iOS capture is 1800s end to end — about 18
/// minutes of build, install and fixture staging, then 12 minutes of drive —
/// and an iPad profile capturing two shots still takes 1072s because the
/// build dominates. Android on a physical device is 506s. 90 minutes is the
/// same number `nativeSuiteTimeout` carries, for the same reason: the iOS
/// build is the long pole, and a deadline that fires on a cold CI build
/// manufactures failures nobody can act on.
const shotsDeadline = Duration(minutes: 90);

/// A [ProcessRunner] that spawns through [starter] and kills what overruns.
///
/// `Process.run` has no deadline and no pid, so a wedged child runs forever
/// and survives its parent — measured during this epic as an orphaned
/// `flutter_tester` still burning CPU 34 minutes after the run that spawned
/// it had gone. This keeps the `ProcessRunner` shape every `shots/` caller
/// and every `shots/` test already uses, and buys the deadline underneath it.
///
/// A timeout is reported as a non-zero [ProcessResult], not thrown: the
/// caller already turns a non-zero exit into a verdict, and a throw here
/// would mean a second way to say the same thing.
ProcessRunner deadlineRunner({
  required ProcessStarter starter,
  Duration timeout = shotsDeadline,
  bool Function(int pid)? killPid,
}) =>
    (
      executable,
      arguments, {
      workingDirectory,
      environment,
    }) async {
      final Process child;
      try {
        child = await starter(
          executable,
          arguments,
          workingDirectory: workingDirectory,
          environment: environment,
        );
      } on ProcessException catch (error) {
        return ProcessResult(
          0,
          error.errorCode == 0 ? 1 : error.errorCode,
          '',
          error.message,
        );
      }

      // Both drained concurrently: a child writing past a pipe buffer on one
      // stream blocks forever while only the other is read.
      final output = Future.wait([
        child.stdout.transform(const Utf8Decoder(allowMalformed: true)).join(),
        child.stderr.transform(const Utf8Decoder(allowMalformed: true)).join(),
      ]);

      try {
        final code = await child.exitCode.timeout(timeout);
        final streams = await output;
        return ProcessResult(child.pid, code, streams[0], streams[1]);
      } on TimeoutException {
        // The tree, not the pid: a `flutter drive` that wedges has a build tool
        // or a device daemon under it, and killing only the parent is what
        // leaves the orphan behind.
        await killTree(child, starter, killPid: killPid ?? Process.killPid);
        return ProcessResult(
          child.pid,
          1,
          '',
          '$executable timed out after ${timeout.inMilliseconds}ms '
              'and was killed with its children.',
        );
      }
    };
