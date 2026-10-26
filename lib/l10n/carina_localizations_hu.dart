// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class CarinaLocalizationsHu extends CarinaLocalizations {
  CarinaLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Hozzáadás mindenképpen';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Megnyitás: \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ez az elem egyezik egy már meglévővel a gyűjteményedben.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ez az elem már megtalálható a gyűjteményedben.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ez az elem talán már megtalálható a gyűjteményedben.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Már szerepel a gyűjteményedben';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'A platform nem támogatott';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Engedélyezze a tárolási jogosultságot a beállításokban';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Tárolási engedély szükséges az elemek hozzáadásához';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Valami hiba történt. Kérjük, próbáld újra.';

  @override
  String get collectionActionEdit => 'Részletek szerkesztése';

  @override
  String get collectionFabOpenActions => 'Hozzáadási lehetőségek megnyitása';

  @override
  String get collectionFilterAll => 'Összes';

  @override
  String get collectionOfflineMode => 'Offline mód';

  @override
  String get collectionSearchHint => 'Keresés';

  @override
  String get collectionSortTooltip => 'Rendezés';

  @override
  String get commonDownloadFailedRetry =>
      'A letöltés nem sikerült. Koppintson duplán az újrapróbálkozáshoz.';

  @override
  String get commonError => 'Hiba';

  @override
  String get commonGotIt => 'Értem';

  @override
  String get commonLoading => 'Betöltés...';

  @override
  String get commonRetry => 'Újrapróbálás';

  @override
  String get commonUnknown => 'Ismeretlen';
}
