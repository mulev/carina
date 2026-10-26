// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swedish (`sv`).
class CarinaLocalizationsSv extends CarinaLocalizations {
  CarinaLocalizationsSv([String locale = 'sv']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Lägg till ändå';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Öppna \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Det här objektet matchar ett som redan finns i din samling.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Det här objektet finns redan i din samling.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Det här objektet kanske redan finns i din samling.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Redan i din samling';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plattformen stöds inte';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Aktivera lagringsbehörighet i inställningarna';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Lagringsbehörighet krävs för att lägga till objekt';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Något gick fel. Vänligen försök igen.';

  @override
  String get collectionActionEdit => 'Redigera detaljer';

  @override
  String get collectionFabOpenActions => 'Öppna lägg till-alternativ';

  @override
  String get collectionFilterAll => 'Alla';

  @override
  String get collectionOfflineMode => 'Offlineläge';

  @override
  String get collectionSearchHint => 'Sök';

  @override
  String get collectionSortTooltip => 'Sortera';

  @override
  String get commonDownloadFailedRetry =>
      'Nedladdningen misslyckades. Tryck två gånger för att försöka igen.';

  @override
  String get commonError => 'Fel';

  @override
  String get commonGotIt => 'Uppfattat';

  @override
  String get commonLoading => 'Laddar...';

  @override
  String get commonRetry => 'Försök igen';

  @override
  String get commonUnknown => 'Okänd';
}
