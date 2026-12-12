/// The Flutter toolchain carina supports, as data.
///
/// Compiled in rather than read from a file, because a `carina_cli` installed
/// with `dart pub global activate` has no carina checkout to read: the app it
/// is pointed at is the only tree on disk. That makes this a second copy of
/// what carina's own `.fvmrc` and `pubspec.yaml` say — and copies go stale, so
/// `carina/test/package/supported_toolchain_lock_test.dart` fails the moment
/// one side moves without the other.
///
/// Not carina's release number. Carina versions itself (`0.1.0` today); this
/// is the floor every app built on carina is held to.
abstract final class SupportedToolchain {
  /// The Flutter version an app's `.fvmrc` must name.
  static const flutter = '3.44.7';

  /// The constraint an app's `environment.sdk` must carry.
  static const dartSdk = '^3.12.0';

  /// The floor an app's `environment.flutter` must carry. The pin lives in
  /// `.fvmrc`; this is pub's view of it.
  static const flutterConstraint = '>=$flutter';

  /// The file `fvm` reads, as carina writes it when there is none.
  ///
  /// Two writers need these bytes: `carina sync` repairs an absent or
  /// unreadable `.fvmrc` with them, and `carina new` seeds the target
  /// directory with them before the first Flutter command runs. A second
  /// copy of the literal is how the two drift.
  static const fvmrcBody = '{\n  "flutter": "$flutter"\n}\n';
}
