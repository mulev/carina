// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Icelandic (`is`).
class CarinaLocalizationsIs extends CarinaLocalizations {
  CarinaLocalizationsIs([String locale = 'is']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Bæta við engu að síður';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Opna \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Þetta atriði samsvarar einu sem þegar er í safninu þínu.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Þetta atriði er þegar í safninu þínu.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Þetta atriði gæti þegar verið í safninu þínu.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Þegar í safninu þínu';

  @override
  String get acquisitionPermissionPlatformNotSupported => 'Kerfi ekki stutt';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Virkjaðu geymsluheimild í stillingum';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Geymsluheimild er nauðsynleg til að bæta við atriðum';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Eitthvað fór úrskeiðis. Reyndu aftur.';

  @override
  String get collectionActionEdit => 'Breyta upplýsingum';

  @override
  String get collectionFabOpenActions => 'Opna bætivalmynd';

  @override
  String get collectionFilterAll => 'Allt';

  @override
  String get collectionOfflineMode => 'Offline-hamur';

  @override
  String get collectionSearchHint => 'Leita';

  @override
  String get collectionSortTooltip => 'Raða';

  @override
  String get commonDownloadFailedRetry =>
      'Niðurhal mistókst. Ýttu tvisvar til að reyna aftur.';

  @override
  String get commonError => 'Villa';

  @override
  String get commonGotIt => 'Í lagi';

  @override
  String get commonLoading => 'Hleður...';

  @override
  String get commonRetry => 'Reyna aftur';

  @override
  String get commonUnknown => 'Óþekkt';
}
