import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/integration_suite.dart';
import 'package:test/test.dart';

import '../helpers/integration_project.dart';
import '../helpers/testing_project.dart';

/// What the suite answers when nothing, or almost nothing, ran.
///
/// Its own file because `integration_suite_test.dart` is a device-matrix
/// suite whose fixtures are always edited together; these cases drive no
/// device at all, so they belong beside each other rather than inside that
/// file's LOC waiver.
void main() {
  test('every platform skipped proves nothing and says so', () async {
    final app = integrationApp();
    final terminal = RecordingStdout();
    final host = integrationHost();

    final outcome = await runIntegration(
      host,
      app: app,
      targets: const [],
      skips: const [
        SuiteVerdict.skipped('Android', 'explicitly skipped'),
        SuiteVerdict.skipped('iOS', 'explicitly skipped'),
      ],
      terminal: terminal,
    );

    expect(outcome.isSkipped, isTrue);
    expect(outcome.isFailure, isFalse);
    expect(outcome.exitCode, 0);
    expect(outcome.label, integrationSuiteLabel);
    expect(
      terminal.text,
      isNot(contains('All requested suites ran and passed.')),
      reason: 'nothing ran, so there is nothing that passed (`carina-jri`)',
    );
    expect(terminal.text, contains('No suite ran'));
    expect(terminal.text, contains('This run proved nothing.'));
  });

  test(
    'a declared platform that would not start fails and reads as a skip',
    () async {
      final app = integrationApp();
      final host = integrationHost();

      final outcome = await runIntegration(
        host,
        app: app,
        targets: const [],
        skips: const [SuiteVerdict.notRun('Android', 'AND1 would not start.')],
      );

      // The pair an exit code cannot carry: the table prints a skip and the run
      // still fails.
      expect(outcome.isSkipped, isTrue);
      expect(outcome.isFailure, isTrue);
      expect(outcome.reason, contains('would not start'));
    },
  );
}
