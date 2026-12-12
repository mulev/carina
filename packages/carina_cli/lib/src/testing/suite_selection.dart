import 'package:args/args.dart';

import 'integration_suite.dart' show integrationSuiteLabel;
import 'native_suite.dart' show nativeSuiteLabel;
import 'unit_suite.dart' show unitSuiteLabel;

/// The suites `carina test all` dispatches, in the order it dispatches them.
///
/// Fastest first: a unit failure should land before a Gradle daemon has
/// started, which is the order `fablum/scripts/run_all_tests.sh:292-300` runs
/// them in. Each carries the label its summary row and its skip notice print,
/// so one spelling serves both.
enum TestSuiteId {
  /// `flutter test` — headless, seconds.
  unit(unitSuiteLabel),

  /// Android Robolectric plus iOS XCTest — minutes, needs a simulator.
  native(nativeSuiteLabel),

  /// The device-bound app flows — longest, needs a device per platform.
  integration(integrationSuiteLabel);

  const TestSuiteId(this.label);

  /// The name this suite reports under.
  final String label;
}

/// The suites [args] excludes, from the six selection flags.
///
/// `--unit-only` and friends are the two matching `--skip-*` flags spelled
/// shorter (`run_all_tests.sh:97-99`), so they compose with them rather than
/// overriding them. An empty result means every suite runs; a result of all
/// three means the caller excluded the whole run, which `AllCommand` reports
/// as a usage error.
Set<TestSuiteId> skippedSuites(ArgResults args) => {
  if (args.flag('skip-unit') ||
      args.flag('native-only') ||
      args.flag('integration-only'))
    TestSuiteId.unit,
  if (args.flag('skip-native') ||
      args.flag('unit-only') ||
      args.flag('integration-only'))
    TestSuiteId.native,
  if (args.flag('skip-integration') ||
      args.flag('unit-only') ||
      args.flag('native-only'))
    TestSuiteId.integration,
};
