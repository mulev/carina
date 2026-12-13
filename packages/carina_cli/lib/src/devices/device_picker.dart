import 'dart:convert';
import 'dart:io';

import 'device.dart';

/// True only when a human could answer a prompt right now.
///
/// `/dev/tty` exists and is world-readable even with no controlling terminal,
/// so a readability test lies — the only honest answer is to open it. Port of
/// `fablum/scripts/run_integration_tests.sh:158-163`, where getting this wrong
/// cost a measured 2 GiB of retry-loop log in 24 minutes.
bool hasTty() {
  try {
    File('/dev/tty').openSync().closeSync();
    return true;
  } on FileSystemException {
    return false;
  }
}

/// [found] in the order an unattended run takes them.
///
/// Physical first, then a running virtual device, then a stopped one. Three
/// passes rather than a sort: `List.sort` is not stable, and scan order inside
/// a tier is fablum's rule, kept.
List<Device> orderCandidates(List<Device> found) => [
  for (final device in found)
    if (!device.isVirtual) device,
  for (final device in found)
    if (device.isVirtual && device.isRunning) device,
  for (final device in found)
    if (device.isVirtual && !device.isRunning) device,
];

/// The tier [device] won its place in, as the listing and the JSON name it.
String deviceTier(Device device) => switch (device) {
  _ when !device.isVirtual => 'physical',
  _ when device.isRunning => 'running-virtual',
  _ => 'stopped-virtual',
};

/// The one device out of [candidates] this run will use, or null when there
/// is none.
///
/// [explicitId] wins outright and skips the ordering — `--device`,
/// `--android-device` and `--ios-device` are the caller saying they know.
/// [interactive] is `hasTty()` at the call site: with several candidates and a
/// terminal, the full ordered list is offered and the answer is read from
/// `/dev/tty`; without one, the first is taken and the choice is logged.
///
/// [ask] replaces the terminal read in tests; null is the real one.
Device? pickDevice(
  List<Device> candidates, {
  required bool interactive,
  String? explicitId,
  String? Function(String question)? ask,
}) {
  if (explicitId != null) {
    for (final device in candidates) {
      if (device.id == explicitId) return device;
    }
    return null;
  }
  if (candidates.isEmpty) return null;

  final ordered = orderCandidates(candidates);
  if (ordered.length == 1) return ordered.single;

  print('  Multiple devices found:');
  for (var i = 0; i < ordered.length; i++) {
    print('    ${i + 1}) ${describeDevice(ordered[i])}');
  }
  if (!interactive) {
    print('  No terminal to ask on — taking the first device.');
    return ordered.first;
  }
  while (true) {
    final answer = (ask ?? _readTtyLine)(
      '\n  Select device [1-${ordered.length}]: ',
    );
    // EOF leaves the pick at the first rather than re-prompting forever —
    // run_integration_tests.sh:284-285.
    if (answer == null) return ordered.first;
    final choice = int.tryParse(answer.trim());
    if (choice != null && choice >= 1 && choice <= ordered.length) {
      return ordered[choice - 1];
    }
    stderr.writeln('  Enter a number between 1 and ${ordered.length}.');
  }
}

/// [device] as one line a human reads in the prompt and in the listing.
String describeDevice(Device device) {
  final kind = switch (device) {
    _ when !device.isVirtual => 'physical',
    _ when deviceFamily(device.targetPlatform) == 'ios' =>
      device.isRunning ? 'simulator (booted)' : 'simulator (shut down)',
    _ => 'emulator (running)',
  };
  return '${device.name} • ${device.id} • $kind';
}

/// Writes [question] to stderr and reads one line back from `/dev/tty`.
///
/// Not `stdin`: a runner invoked from a validator has its stdin piped, which
/// is the case the terminal read exists for.
String? _readTtyLine(String question) {
  stderr.write(question);
  final tty = File('/dev/tty').openSync();
  try {
    final bytes = <int>[];
    while (true) {
      final byte = tty.readByteSync();
      if (byte < 0) return bytes.isEmpty ? null : utf8.decode(bytes);
      if (byte == 0x0a) break;
      bytes.add(byte);
    }
    return utf8.decode(bytes);
  } finally {
    tty.closeSync();
  }
}
