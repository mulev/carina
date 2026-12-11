import 'dart:io';

/// How a child meant to outlive this run is started. [startDetached]
/// satisfies it; a suite passes a fake and reads back the argv.
typedef DetachedSpawn =
    Future<void> Function(String executable, List<String> arguments);

/// Starts [executable] with no pipes and no parent, and forgets it.
///
/// For the one child carina starts and does not own: an Android emulator.
/// It has to outlive the suite that asked for it — the next run should find
/// it already up — and it writes for as long as it lives.
///
/// Neither of the obvious shapes works. A tracked `ProcessStarter` child
/// keeps a `Process` whose streams someone must drain, and a drain
/// subscription keeps the Dart VM alive: the command would print its summary
/// and then hang until the developer closed the emulator window. Leaving the
/// pipes unread is worse — the emulator blocks once the buffer fills.
/// [ProcessStartMode.detached] gives the child no pipes at all and no exit
/// code to wait for, which is exactly the relationship carina wants with it.
///
/// Not a mode on `ProcessStarter` for the same reason `startInherited` is
/// not: every other caller owns the bytes it streams, and threading a mode
/// through would charge all of them for a case none of them has.
Future<void> startDetached(String executable, List<String> arguments) async {
  await Process.start(executable, arguments, mode: ProcessStartMode.detached);
}
