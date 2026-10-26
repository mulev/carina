// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class CarinaLocalizationsNl extends CarinaLocalizations {
  CarinaLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Toch toevoegen';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Open \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dit item komt overeen met een item dat al in je collectie staat.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dit item staat al in je collectie.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dit item staat misschien al in je collectie.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Al in je collectie';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platform niet ondersteund';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Schakel opslagmachtiging in via instellingen';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Opslagmachtiging is vereist om items toe te voegen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Er is iets misgegaan. Probeer het opnieuw.';

  @override
  String get collectionActionEdit => 'Details bewerken';

  @override
  String get collectionFabOpenActions => 'Toevoegopties openen';

  @override
  String get collectionFilterAll => 'Alles';

  @override
  String get collectionOfflineMode => 'Offlinemodus';

  @override
  String get collectionSearchHint => 'Zoeken';

  @override
  String get collectionSortTooltip => 'Sorteren';

  @override
  String get commonDownloadFailedRetry =>
      'Downloaden mislukt. Dubbeltik om het opnieuw te proberen.';

  @override
  String get commonError => 'Fout';

  @override
  String get commonGotIt => 'Begrepen';

  @override
  String get commonLoading => 'Laden...';

  @override
  String get commonRetry => 'Opnieuw proberen';

  @override
  String get commonUnknown => 'Onbekend';
}
