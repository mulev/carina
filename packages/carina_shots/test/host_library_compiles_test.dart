import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `package:carina_shots/host.dart` has to compile on the plain Dart VM.
///
/// The driver half of a capture is a host program: `flutter drive` compiles
/// `test_driver/store_assets_driver.dart` with the VM target, where nothing
/// of Flutter's engine exists. A library that reaches `flutter_test` from
/// there does not merely fail to link — it crashes the front end inside the
/// FFI transformer, with a message that names neither the import nor the
/// package. So the check is the compile itself.
void main() {
  test(
    'the host library compiles for the Dart VM',
    () {
      final probe = Directory('build/host_probe')..createSync(recursive: true);
      addTearDown(() => probe.deleteSync(recursive: true));
      File('${probe.path}/probe.dart').writeAsStringSync('''
import 'package:carina_shots/host.dart';

void main() {
  serveShotCaptures;
}
''');

      // Not `Platform.resolvedExecutable`: under `flutter test` that is
      // `flutter_tester`, which takes a Dart snapshot and hangs on anything
      // else. The SDK that is running this test is the one to compile with.
      final root = Platform.environment['FLUTTER_ROOT'];
      final compiled =
          Process.runSync(root == null ? 'dart' : '$root/bin/dart', [
            'compile',
            'kernel',
            '${probe.path}/probe.dart',
            '-o',
            '${probe.path}/probe.dill',
          ]);
      expect(
        compiled.exitCode,
        0,
        reason:
            'the driver cannot import this:\n${compiled.stdout}'
            '\n${compiled.stderr}',
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
