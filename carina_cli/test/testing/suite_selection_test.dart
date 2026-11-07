import 'package:args/args.dart';
import 'package:carina_cli/src/testing/suite_selection.dart';
import 'package:test/test.dart';

/// The six selection flags, parsed the way `AllCommand` declares them.
ArgResults selection(List<String> args) =>
    (ArgParser()
          ..addFlag('skip-unit', negatable: false)
          ..addFlag('skip-native', negatable: false)
          ..addFlag('skip-integration', negatable: false)
          ..addFlag('unit-only', negatable: false)
          ..addFlag('native-only', negatable: false)
          ..addFlag('integration-only', negatable: false))
        .parse(args);

void main() {
  test('the suites are declared fastest first', () {
    expect(TestSuiteId.values, [
      TestSuiteId.unit,
      TestSuiteId.native,
      TestSuiteId.integration,
    ]);
  });

  test('every suite carries the label its summary row prints', () {
    expect(TestSuiteId.unit.label, 'Unit / widget tests');
    expect(TestSuiteId.native.label, 'Native unit tests');
    expect(TestSuiteId.integration.label, 'Integration tests');
  });

  test('no flag excludes nothing', () {
    expect(skippedSuites(selection([])), isEmpty);
  });

  test('--skip-unit excludes the unit suite and nothing else', () {
    expect(skippedSuites(selection(['--skip-unit'])), {TestSuiteId.unit});
  });

  test('--skip-native excludes the native suite and nothing else', () {
    expect(skippedSuites(selection(['--skip-native'])), {TestSuiteId.native});
  });

  test(
    '--skip-integration excludes the integration suite and nothing else',
    () {
      expect(skippedSuites(selection(['--skip-integration'])), {
        TestSuiteId.integration,
      });
    },
  );

  test('--unit-only excludes native and integration', () {
    expect(skippedSuites(selection(['--unit-only'])), {
      TestSuiteId.native,
      TestSuiteId.integration,
    });
  });

  test('--native-only excludes unit and integration', () {
    expect(skippedSuites(selection(['--native-only'])), {
      TestSuiteId.unit,
      TestSuiteId.integration,
    });
  });

  test('--integration-only excludes unit and native', () {
    expect(skippedSuites(selection(['--integration-only'])), {
      TestSuiteId.unit,
      TestSuiteId.native,
    });
  });

  test('--unit-only composes with --skip-unit instead of overriding it', () {
    // The two families compose, which is what makes the all-excluded case
    // reachable from a combination nobody spelled out
    // (`run_all_tests.sh:97-99`).
    expect(
      skippedSuites(selection(['--unit-only', '--skip-unit'])),
      TestSuiteId.values.toSet(),
    );
  });

  test('the three --skip-* flags together exclude everything', () {
    expect(
      skippedSuites(
        selection(['--skip-unit', '--skip-native', '--skip-integration']),
      ),
      TestSuiteId.values.toSet(),
    );
  });
}
