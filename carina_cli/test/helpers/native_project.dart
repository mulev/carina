import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'recording_process_starter.dart';

/// The simulator [nativeHost] reports, booted.
const nativeSimulator = 'B1C2D3E4-0000-0000-0000-000000000001';

/// A JDK home on disk, which [nativeHost] reports as a JDK 17.
///
/// The `bin/java` has to be a real file: the ladder tests for it before
/// spawning, which is what stops a stage naming a deleted home from costing a
/// probe.
String jdkHome() {
  final home = Directory.systemTemp.createTempSync('carina_jdk_');
  addTearDown(() => home.deleteSync(recursive: true));
  File(p.join(home.path, 'bin', 'java'))
    ..createSync(recursive: true)
    ..writeAsStringSync('#!/bin/sh\n');
  return home.path;
}

/// A temp app with a resolved `.dart_tool`, and an `android/gradlew` only when
/// [wrapper] is true.
TargetApp nativeApp({bool wrapper = true}) {
  final root = Directory.systemTemp.createTempSync('carina_native_');
  addTearDown(() => root.deleteSync(recursive: true));
  if (wrapper) withGradleWrapper(TargetApp.at(root.path));
  File(p.join(root.path, '.dart_tool', 'package_config.json'))
    ..createSync(recursive: true)
    ..writeAsStringSync('{"configVersion": 2, "packages": []}');
  return TargetApp.at(root.path);
}

/// [app] with a Gradle wrapper, so the Android branch has something to run.
TargetApp withGradleWrapper(TargetApp app) {
  File(p.join(app.root, 'android', 'gradlew'))
    ..createSync(recursive: true)
    ..writeAsStringSync('#!/bin/sh\n');
  return app;
}

/// A host answering every tool the native suite runs, with nothing spawned.
///
/// [jdk] is the only JDK 17+ on this machine — every other `bin/java` answers
/// as a JDK 11, so a case cannot pass because the developer happens to have
/// Android Studio installed. [tracked] is the exit code of
/// `git ls-files --error-unmatch pubspec.lock` and [enforced] that of
/// `flutter pub get --enforce-lockfile`; [gradleExit] holds the Gradle child
/// open so a case can prove two branches overlapped, and [spy] sees every call
/// on its way past.
RecordingProcessStarter nativeHost({
  String? jdk,
  int tracked = 0,
  int enforced = 0,
  int gradle = 0,
  int xcodebuild = 0,
  List<String> gradlePrints = const ['BUILD SUCCESSFUL in 3s'],
  Future<int>? gradleExit,
  void Function(RecordedStart call)? spy,
}) => RecordingProcessStarter((call) {
  spy?.call(call);
  if (call.executable == 'git') return scriptedProcess(exitCode: tracked);
  if (p.basename(call.executable) == 'java') {
    final home = p.dirname(p.dirname(call.executable));
    return scriptedProcess(
      stderr: ['openjdk version "${home == jdk ? 17 : 11}.0.9"'],
    );
  }
  if (call.executable == '/usr/libexec/java_home' ||
      call.executable == 'which') {
    return scriptedProcess(exitCode: 1);
  }
  if (p.basename(call.executable) == 'gradlew') {
    return (
      stdout: gradlePrints,
      stderr: const <String>[],
      exitCode: gradleExit ?? Future.value(gradle),
    );
  }
  if (call.executable == 'xcrun') {
    if (call.arguments.first == '--find') return scriptedProcess();
    if (call.arguments[1] == 'list') {
      return scriptedProcess(
        stdout: [
          jsonEncode({
            'devices': {
              'iOS-18-0': [
                {'udid': nativeSimulator, 'state': 'Booted'},
              ],
            },
          }),
        ],
      );
    }
    return scriptedProcess();
  }
  if (call.executable == 'xcodebuild') {
    return scriptedProcess(
      stdout: const ['** TEST SUCCEEDED **'],
      exitCode: xcodebuild,
    );
  }
  if (call.arguments.first == 'pub') return scriptedProcess(exitCode: enforced);
  if (call.arguments.first == 'devices') {
    return scriptedProcess(
      stdout: [
        jsonEncode([
          {
            'id': nativeSimulator,
            'name': 'iPhone 16 Pro',
            'targetPlatform': 'ios',
            'emulator': true,
          },
        ]),
      ],
    );
  }
  return scriptedProcess();
});
