import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../l10n/carina_localizations.dart';

/// Android 13. From this level the media permissions replace the blanket
/// storage one, and asking for the old one is refused outright.
const _scopedStorageSdk = 33;

/// How the platform answered a request to read the user's files.
enum StoragePermissionResult {
  /// The app may read the file the user picked.
  granted,

  /// The user said no, and may be asked again.
  denied,

  /// The user said no for good. Only the system settings can change it, which
  /// the caller may open with `openAppSettings()` from `permission_handler`.
  permanentlyDenied,

  /// Neither Android nor iOS — there is no permission to ask for here.
  unsupportedPlatform;

  /// Carina's sentence for this outcome, so neither consumer writes its own.
  ///
  /// Null for [granted]: nothing needs saying when the answer was yes.
  String? message(CarinaLocalizations l10n) => switch (this) {
    StoragePermissionResult.granted => null,
    StoragePermissionResult.denied => l10n.acquisitionPermissionStorageRequired,
    StoragePermissionResult.permanentlyDenied =>
      l10n.acquisitionPermissionStorageEnableInSettings,
    StoragePermissionResult.unsupportedPlatform =>
      l10n.acquisitionPermissionPlatformNotSupported,
  };
}

/// Asks the platform for permission to read the user's files.
///
/// Android 13 and later grants media access per type, so the request is for
/// photos there and for storage below it; iOS has one storage permission.
/// Anywhere else — a desktop host, a test runner — there is nothing to ask,
/// and the caller decides whether that is a refusal or a non-event.
///
/// Carina shows nothing. The outcome carries its own wording through
/// [StoragePermissionResult.message], and where it appears is the app's.
Future<StoragePermissionResult> requestStoragePermission() async {
  if (Platform.isAndroid) {
    final android = await DeviceInfoPlugin().androidInfo;
    final permission = android.version.sdkInt >= _scopedStorageSdk
        ? Permission.photos
        : Permission.storage;
    return _resultOf(await permission.request());
  }
  if (Platform.isIOS) return _resultOf(await Permission.storage.request());
  return StoragePermissionResult.unsupportedPlatform;
}

StoragePermissionResult _resultOf(PermissionStatus status) => switch (status) {
  PermissionStatus.granted ||
  PermissionStatus.limited ||
  PermissionStatus.provisional => StoragePermissionResult.granted,
  PermissionStatus.permanentlyDenied ||
  PermissionStatus.restricted => StoragePermissionResult.permanentlyDenied,
  PermissionStatus.denied => StoragePermissionResult.denied,
};
