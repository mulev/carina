/// The host half of a `flutter drive` run, at the app root.
///
/// Constant rather than config: fablum and komiro both keep it at
/// `integration_test_driver.dart` (`fablum/integration_test_driver.dart:1-3`,
/// `komiro/integration_test_driver.dart:1-3`), so there is no second value to
/// configure for. An app that declares `device_only` entries without this file
/// is a configuration error, reported by the command as exit 2.
const integrationDriver = 'integration_test_driver.dart';

/// Tells a driven test it is running on a real device, not the host.
const deviceTestsDefine = '--dart-define=CARINA_DEVICE_TESTS=true';

/// Phase 1 — the whole entrypoint in one build and one install.
///
/// `--no-test-assets` is not an optimisation: on a device the suite reads its
/// assets from the installed app bundle, so the host-side copy in
/// `build/unit_test_assets` is dead weight — and it is a shared path every
/// parallel branch writes at once, which crashed the tool with
/// "impellerc failure: Could not write file to
/// build/unit_test_assets/shaders/stretch_effect.frag"
/// (`fablum/scripts/run_integration_tests.sh:432-436`).
///
/// `--no-pub` is what keeps the one-resolution-per-run guarantee honest:
/// `DependencyResolution.resolveOnce` runs before any device work, and nothing
/// downstream may mutate a lock file.
List<String> phaseOneArgs({
  required String entrypoint,
  required String deviceId,
  String? flavor,
  bool verbose = false,
}) => [
  'test',
  '--no-pub',
  entrypoint,
  '--no-test-assets',
  if (flavor != null) ...['--flavor', flavor],
  '-d',
  deviceId,
  // --verbose means "show me everything flutter printed", which is exactly
  // what dropping the reporter override does.
  if (!verbose) ...['--reporter', 'expanded'],
];

/// Phase 2 — one `device_only` file, driven, for the gestures and hardware a
/// `flutter test` run on a device cannot reach.
///
/// [target] is passed through unchanged: `CarinaTestsConfig.deviceOnly` holds
/// paths relative to the app root. Fablum joins a bare filename onto
/// `integration_test/` (`run_integration_tests.sh:451-453`) because its list
/// holds filenames; carina takes paths, because `integration_entrypoint` is
/// already a path and a second convention beside it would be the only thing to
/// remember.
List<String> phaseTwoArgs({
  required String target,
  required String deviceId,
  String? flavor,
}) => [
  'drive',
  '--no-pub',
  '--driver',
  integrationDriver,
  '--target',
  target,
  deviceTestsDefine,
  if (flavor != null) ...['--flavor', flavor],
  '-d',
  deviceId,
];

/// `--file` mode for a file that is not `device_only`.
///
/// `--concurrency=1` appears here and nowhere else, exactly as in fablum
/// (`run_integration_tests.sh:490` sets it; `:437-441` does not). The scripts
/// record no measurement for it, so it is carried verbatim rather than
/// dropped — one file on one device has nothing to gain from concurrency.
List<String> singleFileArgs({
  required String target,
  required String deviceId,
  String? flavor,
  bool verbose = false,
}) => [
  'test',
  '--no-pub',
  target,
  '--concurrency=1',
  '--no-test-assets',
  if (flavor != null) ...['--flavor', flavor],
  '-d',
  deviceId,
  if (!verbose) ...['--reporter', 'expanded'],
];
