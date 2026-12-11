import '../devices/device.dart';
import '../devices/device_picker.dart';
import '../proc/suite_verdict.dart';

/// One device the suite will run on.
typedef IntegrationTarget = ({
  /// `android` or `ios` — the half of the suite this target belongs to.
  String platform,

  /// The id `flutter test -d`, `adb -s` and `simctl` all take.
  String deviceId,

  /// How a summary line names it: `Android — Pixel 8`.
  String label,

  /// True for an emulator or a simulator.
  bool isVirtual,

  /// False for a simulator the scan found shut down.
  bool isRunning,
});

/// What this invocation runs, and what it will not.
///
/// [skips] holds one verdict per platform that produced no target.
/// `SuiteVerdict.skipped` is the caller's decision and leaves the exit code
/// alone; `SuiteVerdict.notRun` is the environment's and fails the run. The
/// two constructors *are* the skip policy — there is no third state
/// (`fablum/scripts/run_integration_tests.sh:169-183`).
typedef IntegrationTargets = ({
  /// Every device this invocation runs, Android first.
  List<IntegrationTarget> targets,

  /// One verdict per declared platform that produced no target.
  List<SuiteVerdict> skips,
});

/// The fix line an Android `notRun` carries.
const androidSkipFix =
    'Start an emulator or attach a device, then re-run — '
    'or pass --skip-android to run without it.';

/// The fix line an iOS `notRun` carries.
const iosSkipFix =
    'Boot a simulator (open -a Simulator) or attach a device, '
    'then re-run — or pass --skip-ios to run without it.';

/// Decides the device matrix for one invocation.
///
/// [attached] is `DeviceScan.attached`'s output: non-desktop devices only,
/// already ordered physical → running virtual → stopped virtual within each
/// platform by `pickDevice`. [declared] is `carina.yaml`'s `platforms:` block
/// intersected with the two platforms this suite can drive. [interactive] is
/// whether a human can answer `pickDevice`'s prompt.
///
/// `--all-devices` is still filtered to declared platforms: a device on a
/// platform the app does not declare has no native project to build
/// (`TargetApp.platformDir`), so including it would turn an attached Apple TV
/// into a run failure.
IntegrationTargets resolveIntegrationTargets({
  required Set<String> declared,
  required List<Device> attached,
  required bool interactive,
  List<String> pinned = const [],
  String? androidDevice,
  String? iosDevice,
  bool allDevices = false,
  bool skipAndroid = false,
  bool skipIos = false,
}) {
  final targets = <IntegrationTarget>[];
  final skips = <SuiteVerdict>[];

  for (final platform in const ['android', 'ios']) {
    final label = platform == 'android' ? 'Android' : 'iOS';
    final fix = platform == 'android' ? androidSkipFix : iosSkipFix;

    if (platform == 'android' ? skipAndroid : skipIos) {
      skips.add(SuiteVerdict.skipped(label, 'explicitly skipped'));
      continue;
    }
    // An undeclared platform is not a skip — the app never asked for it.
    if (!declared.contains(platform)) continue;

    final available = [
      for (final device in attached)
        if (deviceFamily(device.targetPlatform) == platform) device,
    ];
    final named = platform == 'android' ? androidDevice : iosDevice;
    final List<Device> chosen;
    if (pinned.isNotEmpty) {
      // --device wins outright and keeps the caller's order.
      chosen = [
        for (final id in pinned)
          for (final device in available)
            if (device.id == id) device,
      ];
    } else if (allDevices) {
      chosen = available;
    } else {
      // The single pick: phase 3's ordering puts a physical device at the
      // head, so an unattended run takes the phone rather than whichever
      // simulator happened to be awake.
      final one = pickDevice(
        available,
        explicitId: named,
        interactive: interactive,
      );
      chosen = one == null ? const [] : [one];
    }

    if (chosen.isEmpty) {
      // A well-formed invocation against an environment that cannot serve it
      // is `notRun`, the same class of failure as "no device found" — not the
      // usage error `--device` with `--all-devices` is.
      //
      // The pinned wording covers both ways the list can come up empty here:
      // an id nothing is attached under, and an id that is attached as the
      // other platform. `--device <one phone>` on a two-platform app is the
      // second, and "PHONE1 is not attached" would send its reader to check a
      // cable.
      final reason = pinned.isNotEmpty
          ? 'none of ${pinned.join(', ')} is an attached $label device'
          : named != null
          ? '$named is not attached'
          : 'no device found';
      skips.add(SuiteVerdict.notRun(label, '$reason. $fix'));
      continue;
    }
    targets.addAll([
      for (final device in chosen)
        (
          platform: platform,
          deviceId: device.id,
          label: '$label — ${device.name}',
          isVirtual: device.isVirtual,
          isRunning: device.isRunning,
        ),
    ]);
  }
  return (targets: targets, skips: skips);
}
