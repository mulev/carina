import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:carina_cli/src/sync/linux_target.dart';
import 'package:carina_cli/src/sync/sync_report.dart';
import 'package:carina_cli/src/sync/sync_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

class _RecordingTarget implements SyncTarget {
  TargetApp? seenApp;
  CarinaYaml? seenConfig;

  @override
  String get id => 'fake';

  @override
  bool isPresent(TargetApp app) => false;

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    seenApp = app;
    seenConfig = config;
    return const [];
  }
}

void main() {
  group('SyncTarget', () {
    test('apply receives the resolved app and the parsed config', () {
      final app = copyAppTree();
      final config = configOf(app);
      final target = _RecordingTarget();

      expect(target.apply(app, config), isEmpty);
      expect(target.seenApp, same(app));
      expect(target.seenConfig, same(config));
      expect(target.isPresent(app), isFalse);
    });

    test('apply computes changes and writes none', () {
      final app = copyAppTree();
      renameToKomiro(app);
      final before = File(app.linuxCmake).readAsStringSync();

      final changes = const LinuxTarget().apply(app, configOf(app));

      expect(changes.where((c) => c.isWrite), isNotEmpty);
      expect(File(app.linuxCmake).readAsStringSync(), before);
    });
  });
}
