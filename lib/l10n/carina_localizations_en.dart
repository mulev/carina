// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class CarinaLocalizationsEn extends CarinaLocalizations {
  CarinaLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Add anyway';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Open \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'This item matches one already in your collection.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'This item is already in your collection.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'This item may already be in your collection.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Already in your collection';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platform not supported';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Please enable storage permission in settings';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Storage permission is required to add items';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Something went wrong. Please try again.';

  @override
  String get collectionActionEdit => 'Edit Details';

  @override
  String get collectionFabOpenActions => 'Open add options';

  @override
  String get collectionFilterAll => 'All';

  @override
  String get collectionOfflineMode => 'Offline mode';

  @override
  String get collectionSearchHint => 'Search';

  @override
  String get collectionSortTooltip => 'Sort';

  @override
  String get commonDownloadFailedRetry =>
      'Download failed. Double tap to retry.';

  @override
  String get commonError => 'Error';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonUnknown => 'Unknown';
}
