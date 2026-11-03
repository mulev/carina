import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/render_brick.dart';

void main() {
  // The hermetic selftest is the only way to prove a shell runner's contract
  // without a JDK and a simulator in the suite. Its Android and iOS cases are
  // gated on the platforms that rendered, so a single-platform app has to pass
  // it too — which is the half a default render cannot see.
  for (final platforms in const ['ios,android', 'ios', 'android']) {
    test('the rendered native runner passes its contract check on '
        '$platforms', () async {
      final app = await renderBrick(['demo_app', '--platforms', platforms]);

      final selftest = Process.runSync('bash', [
        p.join(app.path, 'scripts', 'selftest_native_runner.sh'),
      ]);

      expect(
        selftest.exitCode,
        0,
        reason: '${selftest.stdout}\n${selftest.stderr}',
      );
    });
  }
}
