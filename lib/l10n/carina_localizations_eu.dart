// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Basque (`eu`).
class CarinaLocalizationsEu extends CarinaLocalizations {
  CarinaLocalizationsEu([String locale = 'eu']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Gehitu hala ere';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Ireki \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Elementu hau zure bilduman dagoen batekin bat dator.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Elementu hau dagoeneko zure bilduman dago.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Elementu hau agian dagoeneko zure bilduman dago.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Dagoeneko zure bilduman dago';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plataforma ez da onartzen';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Mesedez gaitu biltegiratze baimena ezarpenetan';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Biltegiratze baimena behar da elementuak gehitzeko';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Zerbait oker joan da. Mesedez saiatu berriro.';

  @override
  String get collectionActionEdit => 'Xehetasunak editatu';

  @override
  String get collectionFabOpenActions => 'Ireki gehitzeko aukerak';

  @override
  String get collectionFilterAll => 'Guztiak';

  @override
  String get collectionOfflineMode => 'Lineaz kanpoko';

  @override
  String get collectionSearchHint => 'Bilatu';

  @override
  String get collectionSortTooltip => 'Ordenatu';

  @override
  String get commonDownloadFailedRetry =>
      'Deskargak huts egin du. Sakatu bi aldiz berriro saiatzeko.';

  @override
  String get commonError => 'Errorea';

  @override
  String get commonGotIt => 'Ados';

  @override
  String get commonLoading => 'Kargatzen...';

  @override
  String get commonRetry => 'Saiatu berriro';

  @override
  String get commonUnknown => 'Ezezaguna';
}
