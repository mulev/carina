import 'dart:io';

import 'package:path/path.dart' as p;

import '../proc/process_host.dart';

/// The lowest JDK Gradle 8.x accepts.
///
/// `fablum/scripts/run_native_unit_tests.sh:62` pins the same floor, and the
/// reason is in its header at :36: Robolectric runs on the JVM, so Android's
/// native unit tests need no device or emulator — only a JDK this new.
const minJavaMajor = 17;

/// The JDK [minJavaMajor]+ home to run Gradle under, or null when the machine
/// has none.
///
/// [override] is authoritative: when `--java-home` does not point at a usable
/// JDK the answer is null, not the next stage's. Falling through would run the
/// tests under a JDK the caller neither named nor saw
/// (`.bricks/carina_app/__brick__/scripts/…run_native_unit_tests.sh:195-206`;
/// fablum falls through at :214-215).
///
/// Null is never a skip — `runGradleUnitTests` turns it into
/// `SuiteVerdict.notRun`. There is no interactive stage: `--java-home` is the
/// only answer the prompt could take, and this command runs from
/// `validators.conf` and from CI, where there is no terminal to ask on.
Future<String?> locateJdkHome({
  required ProcessStarter starter,
  String? override,
  Map<String, String> environment = const {},
  String? userHome,
}) async {
  // 1. --java-home.
  if (override != null && override.isNotEmpty) {
    return await _accepts(override, starter) ? override : null;
  }

  // 2. The JAVA_HOME the developer's shell already exports.
  final inherited = environment['JAVA_HOME'];
  if (inherited != null && await _accepts(inherited, starter)) return inherited;

  // 3. macOS's own helper, newest qualifying JDK.
  final helper = await capture(starter, '/usr/libexec/java_home', [
    '-v',
    '$minJavaMajor+',
  ]);
  final macHome = helper.stdout.trim();
  if (helper.exitCode == 0 &&
      macHome.isNotEmpty &&
      await _accepts(macHome, starter)) {
    return macHome;
  }

  // 4. The JetBrains Runtime Android Studio ships — the only JDK on a machine
  // that has installed Android Studio and nothing else.
  for (final candidate in _studioJbrHomes(userHome)) {
    if (await _accepts(candidate, starter)) return candidate;
  }

  // 5. `java` on PATH, resolved through its symlink to a home.
  final onPath = await _javaHomeOnPath(starter);
  if (onPath != null && await _accepts(onPath, starter)) return onPath;

  return null;
}

/// The major version in a `java -version` banner, or null when it has none.
///
/// Three spellings exist in the wild and all three are accepted: `"17.0.9"`,
/// the pre-9 scheme `"1.8.0_392"` whose real major is the second field, and a
/// bare `"21"`. Same collapse fablum does with `cut` at
/// `run_native_unit_tests.sh:183-190`.
int? javaMajor(String banner) {
  final quoted = RegExp(r'"([0-9][0-9._]*)"').firstMatch(banner);
  if (quoted == null) return null;
  final fields = quoted.group(1)!.split('.');
  final major = fields.first == '1' && fields.length > 1
      ? fields[1]
      : fields.first;
  return int.tryParse(major);
}

/// Whether [home] holds a runnable `bin/java` of [minJavaMajor] or newer.
///
/// A `bin/java` that is absent, unreadable or not executable is simply not a
/// match: the one-shot capture reports a failed spawn as a non-zero exit, so
/// nothing here throws and no stage can abort the ladder.
Future<bool> _accepts(String home, ProcessStarter starter) async {
  final java = p.join(home, 'bin', 'java');
  if (!File(java).existsSync()) return false;
  final probe = await capture(starter, java, ['-version']);
  // Every JDK ever shipped writes its version banner to stderr; reading both
  // streams costs nothing and survives one that changes its mind.
  final major = javaMajor('${probe.stderr}${probe.stdout}');
  return major != null && major >= minJavaMajor;
}

/// Android Studio's bundled JetBrains Runtime homes, newest name first.
///
/// Globbed rather than hard-coded, because both bundle names carry something
/// variable: the macOS app carries its channel (`Android Studio Preview.app`)
/// and the Linux tarball its version. These are the four locations fablum
/// globs at `run_native_unit_tests.sh:236-244`.
Iterable<String> _studioJbrHomes(String? userHome) sync* {
  final roots = <(String, String, String)>[
    ('/Applications', 'Android Studio', 'Contents/jbr/Contents/Home'),
    if (userHome != null)
      (
        p.join(userHome, 'Applications'),
        'Android Studio',
        'Contents/jbr/Contents/Home',
      ),
    ('/opt', 'android-studio', 'jbr'),
    if (userHome != null) (userHome, 'android-studio', 'jbr'),
  ];
  for (final (parent, prefix, tail) in roots) {
    final directory = Directory(parent);
    if (!directory.existsSync()) continue;
    final matches =
        directory
            .listSync()
            .whereType<Directory>()
            .where((entry) => p.basename(entry.path).startsWith(prefix))
            .toList()
          ..sort((a, b) => b.path.compareTo(a.path));
    for (final match in matches) {
      yield p.joinAll([match.path, ...p.posix.split(tail)]);
    }
  }
}

/// The home of the `java` on PATH, resolved through its symlinks.
///
/// `/usr/bin/java` on macOS is a stub that forwards to a real JDK, so the link
/// has to be followed before the two `dirname`s mean anything
/// (`run_native_unit_tests.sh:252-259`).
Future<String?> _javaHomeOnPath(ProcessStarter starter) async {
  final which = await capture(starter, 'which', ['java']);
  final binary = which.stdout.trim();
  if (which.exitCode != 0 || binary.isEmpty) return null;
  final link = File(binary);
  final real = link.existsSync() ? link.resolveSymbolicLinksSync() : binary;
  return p.dirname(p.dirname(real));
}
