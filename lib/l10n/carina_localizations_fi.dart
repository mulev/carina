// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Finnish (`fi`).
class CarinaLocalizationsFi extends CarinaLocalizations {
  CarinaLocalizationsFi([String locale = 'fi']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Lisää silti';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Avaa \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Tämä kohde vastaa yhtä, joka on jo kokoelmassasi.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Tämä kohde on jo kokoelmassasi.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Tämä kohde saattaa olla jo kokoelmassasi.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Jo kokoelmassasi';

  @override
  String get acquisitionPermissionPlatformNotSupported => 'Alustaa ei tueta';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Ota tallennustilan käyttöoikeus käyttöön asetuksissa';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Tallennustilan käyttöoikeus vaaditaan kohteiden lisäämiseen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Jotain meni pieleen. Yritä uudelleen.';

  @override
  String get collectionActionEdit => 'Muokkaa tietoja';

  @override
  String get collectionFabOpenActions => 'Avaa lisäysasetukset';

  @override
  String get collectionFilterAll => 'Kaikki';

  @override
  String get collectionOfflineMode => 'Offline-tila';

  @override
  String get collectionSearchHint => 'Hae';

  @override
  String get collectionSortTooltip => 'Lajittele';

  @override
  String get commonDownloadFailedRetry =>
      'Lataus epäonnistui. Yritä uudelleen kaksoisnapauttamalla.';

  @override
  String get commonError => 'Virhe';

  @override
  String get commonGotIt => 'Selvä';

  @override
  String get commonLoading => 'Ladataan...';

  @override
  String get commonRetry => 'Yritä uudelleen';

  @override
  String get commonUnknown => 'Tuntematon';
}
