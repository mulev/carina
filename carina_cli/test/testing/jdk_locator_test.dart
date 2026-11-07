import 'dart:io';

import 'package:carina_cli/src/testing/jdk_locator.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

/// A JDK home on disk, named [name], with a `bin/java` in it.
///
/// The file has to be real: the ladder tests for it before spawning anything,
/// which is what stops a stage that names a deleted home from costing a probe.
String jdkHome(String name) {
  final home = Directory.systemTemp.createTempSync('carina_jdk_${name}_');
  addTearDown(() => home.deleteSync(recursive: true));
  File(p.join(home.path, 'bin', 'java'))
    ..createSync(recursive: true)
    ..writeAsStringSync('#!/bin/sh\n');
  return home.path;
}

/// A host answering the three kinds of probe the ladder makes.
///
/// A `bin/java` outside [majors] answers as a JDK 11 rather than failing: the
/// machine running this suite may have a real Android Studio or a real
/// `/usr/libexec/java_home`, and a stage has to win because the case said so,
/// not because of what the developer installed.
RecordingProcessStarter javaHost({
  Map<String, int> majors = const {},
  String? macHome,
  String? javaOnPath,
  Set<String> unspawnable = const {},
}) => RecordingProcessStarter((call) {
  if (call.executable == '/usr/libexec/java_home') {
    return macHome == null
        ? scriptedProcess(exitCode: 1)
        : scriptedProcess(stdout: [macHome]);
  }
  if (call.executable == 'which') {
    return javaOnPath == null
        ? scriptedProcess(exitCode: 1)
        : scriptedProcess(stdout: [javaOnPath]);
  }
  if (unspawnable.contains(call.executable)) {
    throw ProcessException(
      call.executable,
      call.arguments,
      'Permission denied',
      13,
    );
  }
  final major = majors[p.dirname(p.dirname(call.executable))] ?? 11;
  return scriptedProcess(stderr: ['openjdk version "$major.0.9" 2026-01-20']);
});

void main() {
  group('javaMajor', () {
    test('reads the modern scheme', () {
      expect(javaMajor('openjdk version "17.0.9" 2023-10-17'), 17);
    });

    test('collapses the pre-9 scheme to its second field', () {
      // The regression `cut -d. -f2` exists for: "1.8.0_392" is Java 8, and
      // reading it as 1 rejects a JDK that is only too old by name.
      expect(javaMajor('java version "1.8.0_392"'), 8);
    });

    test('reads a bare major', () {
      expect(javaMajor('openjdk version "21" 2023-09-19'), 21);
    });

    test('is null for a banner carrying no quoted version', () {
      expect(javaMajor('zsh: command not found: java'), isNull);
    });
  });

  test('--java-home wins and no other stage is probed', () async {
    final home = jdkHome('override');
    final host = javaHost(majors: {home: 17});

    final found = await locateJdkHome(
      starter: host.call,
      override: home,
      environment: {'JAVA_HOME': jdkHome('ignored')},
    );

    expect(found, home);
    expect(host.argv, ['${p.join(home, 'bin', 'java')} -version']);
  });

  test(
    '--java-home is authoritative: a JDK 11 there resolves to null',
    () async {
      // The regression that otherwise runs the tests under a JDK nobody named.
      final named = jdkHome('eleven');
      final inherited = jdkHome('seventeen');
      final host = javaHost(majors: {named: 11, inherited: 17});

      final found = await locateJdkHome(
        starter: host.call,
        override: named,
        environment: {'JAVA_HOME': inherited},
      );

      expect(found, isNull);
      expect(host.argv, ['${p.join(named, 'bin', 'java')} -version']);
    },
  );

  test(r'$JAVA_HOME wins when no override is given', () async {
    final home = jdkHome('inherited');
    final host = javaHost(majors: {home: 21});

    final found = await locateJdkHome(
      starter: host.call,
      environment: {'JAVA_HOME': home},
    );

    expect(found, home);
  });

  test(r'/usr/libexec/java_home wins over a JDK 11 $JAVA_HOME', () async {
    final old = jdkHome('old');
    final helper = jdkHome('helper');
    final host = javaHost(majors: {old: 11, helper: 17}, macHome: helper);

    final found = await locateJdkHome(
      starter: host.call,
      environment: {'JAVA_HOME': old},
      userHome: jdkHome('home_without_studio'),
    );

    expect(found, helper);
    expect(host.argv, contains('/usr/libexec/java_home -v 17+'));
  });

  test("Android Studio's JBR wins when the three above are absent", () async {
    final userHome = Directory.systemTemp.createTempSync('carina_home_');
    addTearDown(() => userHome.deleteSync(recursive: true));
    final jbr = p.join(userHome.path, 'android-studio-2026.1', 'jbr');
    File(p.join(jbr, 'bin', 'java'))
      ..createSync(recursive: true)
      ..writeAsStringSync('#!/bin/sh\n');
    final host = javaHost(majors: {jbr: 17});

    final found = await locateJdkHome(
      starter: host.call,
      userHome: userHome.path,
    );

    expect(found, jbr);
  });

  test('java on PATH is resolved through its symlink', () async {
    final home = jdkHome('on_path');
    // The temp root is itself a symlink on macOS, so the home the ladder
    // reports is the resolved one — which is the point of resolving at all.
    final resolved = Directory(home).resolveSymbolicLinksSync();
    final host = javaHost(
      majors: {resolved: 17},
      javaOnPath: p.join(home, 'bin', 'java'),
    );

    final found = await locateJdkHome(
      starter: host.call,
      userHome: Directory.systemTemp.createTempSync('carina_bare_').path,
    );

    expect(found, resolved);
  });

  test('all five stages exhausted is null', () async {
    final host = javaHost();

    final found = await locateJdkHome(
      starter: host.call,
      userHome: Directory.systemTemp.createTempSync('carina_bare_').path,
    );

    expect(found, isNull);
  });

  test('a bin/java that cannot be spawned is not a match', () async {
    final home = jdkHome('unspawnable');
    final host = javaHost(unspawnable: {p.join(home, 'bin', 'java')});

    final found = await locateJdkHome(starter: host.call, override: home);

    expect(found, isNull);
  });
}
