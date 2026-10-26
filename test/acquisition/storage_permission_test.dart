// New. The donor's `storage_permission_handler_test.dart` had one
// instantiation smoke test and two that asserted toast text from inside the
// handler; carina's handler returns an enum and renders nothing, so each
// outcome is asserted directly instead.
import 'package:carina/acquisition.dart';
import 'package:carina/l10n/carina_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = CarinaLocalizationsEn();

  test('a host that is neither Android nor iOS is unsupported', () async {
    expect(
      await requestStoragePermission(),
      StoragePermissionResult.unsupportedPlatform,
    );
  });

  test('a granted permission has nothing to say', () {
    expect(StoragePermissionResult.granted.message(l10n), isNull);
  });

  test('a denied permission explains that it is needed', () {
    expect(
      StoragePermissionResult.denied.message(l10n),
      l10n.acquisitionPermissionStorageRequired,
    );
  });

  test('a permanently denied permission points at the settings', () {
    expect(
      StoragePermissionResult.permanentlyDenied.message(l10n),
      l10n.acquisitionPermissionStorageEnableInSettings,
    );
  });

  test('an unsupported platform says so', () {
    expect(
      StoragePermissionResult.unsupportedPlatform.message(l10n),
      l10n.acquisitionPermissionPlatformNotSupported,
    );
  });
}
