/// A host screenshot command.
///
/// [stdoutIsImage] is true when the process writes the PNG to stdout and the
/// caller has to save it (`adb exec-out screencap -p`), false when the
/// process writes the file itself (`xcrun simctl io … screenshot <path>`).
typedef CaptureCommand = ({
  String executable,
  List<String> arguments,
  bool stdoutIsImage,
});

/// The file one shot is written to: `<buildRoot>/<locale>/<device>/<shot>.png`.
///
/// Every segment is checked: these arrive over a service extension, and a
/// stray `/` or `..` would write outside the build directory.
String shotOutputPath({
  required String buildRoot,
  required String locale,
  required String device,
  required String shot,
}) {
  for (final segment in [locale, device, shot]) {
    if (segment.isEmpty || segment.contains('/') || segment.contains('..')) {
      throw ArgumentError.value(
        segment,
        'segment',
        'not a single path segment',
      );
    }
  }
  return '$buildRoot/$locale/$device/$shot.png';
}

/// The command that photographs the whole screen of [udid].
///
/// [platform] is the profile's own, as the contract declares it — carina
/// hard-codes no profile key, so the tool is chosen by what the device runs.
///
/// iOS uses `--mask=ignored` so a rounded-corner display still yields the
/// full rectangle; the default punches transparent corners, which a store's
/// device frames would show through.
CaptureCommand captureCommand({
  required String platform,
  required String udid,
  required String outputPath,
}) => switch (platform) {
  'ios' => (
    executable: 'xcrun',
    arguments: [
      'simctl',
      'io',
      udid,
      'screenshot',
      '--type=png',
      '--mask=ignored',
      outputPath,
    ],
    stdoutIsImage: false,
  ),
  'android' => (
    executable: 'adb',
    // exec-out, not shell: shell mangles the binary stream with CRLF.
    arguments: ['-s', udid, 'exec-out', 'screencap', '-p'],
    stdoutIsImage: true,
  ),
  _ => throw ArgumentError.value(
    platform,
    'platform',
    'carina has no screenshot tool for it; it photographs ios and android',
  ),
};
