/// The doctor, run against carina's own reference app.
///
/// Every other doctor suite runs against a fixture or against brick output, so
/// the one app in this repo a developer actually reads was never checked. It
/// drifted: `example/lib/carina.g.dart` had never existed, and `carina doctor
/// --root example` had been failing on its first check since before the
/// example app had a doctor to fail. This file is the comparison nothing was
/// making — and it is also what keeps the generated config current, because a
/// `carina.yaml` edited without `carina generate` turns this red with "The
/// generated config is stale".
library;

import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:test/test.dart';

void main() {
  test('the example app has nothing for the doctor to report', () async {
    // Resolved from the package root the suite runs in, the way
    // `test/l10n/carina_self_config_test.dart` and
    // `test/integration/carina_new_validates_test.dart` reach the checkout.
    final code = await CarinaCommandRunner().run([
      'doctor',
      '--root',
      '../carina/example',
    ]);

    expect(
      code,
      0,
      reason:
          'carina doctor must pass on the app carina ships as its reference; '
          'the findings it printed are above',
    );
  });
}
