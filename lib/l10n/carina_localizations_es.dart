// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class CarinaLocalizationsEs extends CarinaLocalizations {
  CarinaLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Agregar de todas formas';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Abrir \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Este elemento coincide con uno que ya tienes en tu colección.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Este elemento ya está en tu colección.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Este elemento puede que ya esté en tu colección.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Ya está en tu colección';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plataforma no compatible';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Activa el permiso de almacenamiento en los ajustes';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Se requiere permiso de almacenamiento para añadir elementos';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Algo salió mal. Por favor, inténtalo de nuevo.';

  @override
  String get collectionActionEdit => 'Editar detalles';

  @override
  String get collectionFabOpenActions => 'Abrir opciones para añadir';

  @override
  String get collectionFilterAll => 'Todo';

  @override
  String get collectionOfflineMode => 'Modo sin conexión';

  @override
  String get collectionSearchHint => 'Buscar';

  @override
  String get collectionSortTooltip => 'Ordenar';

  @override
  String get commonDownloadFailedRetry =>
      'Error en la descarga. Toca dos veces para reintentar.';

  @override
  String get commonError => 'Error';

  @override
  String get commonGotIt => 'Entendido';

  @override
  String get commonLoading => 'Cargando…';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonUnknown => 'Desconocido';
}
