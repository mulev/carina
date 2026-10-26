// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Catalan Valencian (`ca`).
class CarinaLocalizationsCa extends CarinaLocalizations {
  CarinaLocalizationsCa([String locale = 'ca']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Afegeix igualment';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Obre \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Aquest element coincideix amb un que ja tens a la teva col·lecció.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Aquest element ja es troba a la teva col·lecció.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Aquest element podria ja estar a la teva col·lecció.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Ja és a la teva col·lecció';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plataforma no compatible';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Activa el permís d’emmagatzematge a la configuració';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Es requereix permís d’emmagatzematge per afegir elements';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Alguna cosa ha anat malament. Torna-ho a intentar.';

  @override
  String get collectionActionEdit => 'Editar detalls';

  @override
  String get collectionFabOpenActions => 'Obre les opcions d’addició';

  @override
  String get collectionFilterAll => 'Tot';

  @override
  String get collectionOfflineMode => 'Fora de línia';

  @override
  String get collectionSearchHint => 'Cerca';

  @override
  String get collectionSortTooltip => 'Ordena';

  @override
  String get commonDownloadFailedRetry =>
      'S\'ha produït un error en la baixada. Toqueu dues vegades per tornar-ho a provar.';

  @override
  String get commonError => 'Error';

  @override
  String get commonGotIt => 'D\'acord';

  @override
  String get commonLoading => 'Carregant...';

  @override
  String get commonRetry => 'Torna-ho a intentar';

  @override
  String get commonUnknown => 'Desconegut';
}
