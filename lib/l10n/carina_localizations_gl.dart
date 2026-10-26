// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Galician (`gl`).
class CarinaLocalizationsGl extends CarinaLocalizations {
  CarinaLocalizationsGl([String locale = 'gl']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Engadir de todas formas';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Abrir \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Este elemento coincide cun que xa tes na túa colección.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Este elemento xa está na túa colección.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Este elemento pode que xa estea na túa colección.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Xa está na túa colección';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plataforma non compatible';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Activa o permiso de almacenamento na configuración';

  @override
  String get acquisitionPermissionStorageRequired =>
      'É necesario o permiso de almacenamento para engadir elementos';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Algo foi mal. Por favor, téntao de novo.';

  @override
  String get collectionActionEdit => 'Editar detalles';

  @override
  String get collectionFabOpenActions => 'Abrir opcións de adición';

  @override
  String get collectionFilterAll => 'Todo';

  @override
  String get collectionOfflineMode => 'Modo sen conexión';

  @override
  String get collectionSearchHint => 'Buscar';

  @override
  String get collectionSortTooltip => 'Ordenar';

  @override
  String get commonDownloadFailedRetry =>
      'Produciuse un erro na descarga. Toca dúas veces para tentar de novo.';

  @override
  String get commonError => 'Erro';

  @override
  String get commonGotIt => 'Entendido';

  @override
  String get commonLoading => 'Cargando...';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonUnknown => 'Descoñecido';
}
