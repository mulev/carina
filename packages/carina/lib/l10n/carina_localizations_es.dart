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
  String get catalogAddSourceAction => 'Añadir';

  @override
  String get catalogAddSourceHint => 'Dirección';

  @override
  String get catalogAddSourceTitle => 'Añadir catálogo';

  @override
  String get catalogAddSourceUnreachable => 'Esa dirección no respondió.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Idioma';

  @override
  String get catalogAxisSubject => 'Tema';

  @override
  String get catalogBackToFrontPage => 'Volver a la página de inicio';

  @override
  String get catalogCancelSearch => 'Cancelar búsqueda';

  @override
  String get catalogClearSearch => 'Borrar búsqueda';

  @override
  String get catalogDropKind => 'Quitar el tipo';

  @override
  String get catalogDropLanguage => 'Quitar el idioma';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source tiene $kind y tiene elementos en $language. Pero nada que sea las dos cosas.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'No hay $kind en $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String catalogFailBusy(String source) {
    return '$source está ocupado ahora mismo.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source ya no tiene $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source no ha abierto $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source pide un inicio de sesión que esta aplicación todavía no puede dar.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host respondió con algo que esta aplicación no pudo leer.';
  }

  @override
  String get catalogFrontPage => 'la página de inicio';

  @override
  String get catalogGroupEverythingElse => 'Todo lo demás';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos en esta pantalla, por $axis',
      one: '$count elemento en esta pantalla, por $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'No hay nada en $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Más de este catálogo';

  @override
  String get catalogMoreInformation => 'Más información';

  @override
  String get catalogNothingToAcquire =>
      'No hay formatos disponibles para descargar';

  @override
  String catalogNothingToShow(String source) {
    return '$source no ha publicado nada que mostrar.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source solo ha publicado esto en formato $format, que esta aplicación no puede abrir.';
  }

  @override
  String get catalogOtherFormats => 'Otros formatos';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Esta aplicación filtra los elementos de esta pantalla. El resto del catálogo no cambia.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source responde a esto por su cuenta, así que se filtra todo el catálogo.';
  }

  @override
  String get catalogPillAnyKind => 'Cualquier cosa';

  @override
  String get catalogPillAnyLanguage => 'Cualquier idioma';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tipo · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Idioma · $language';
  }

  @override
  String get catalogRemoveSource => 'Quitar';

  @override
  String catalogResultsFor(String query) {
    return 'Resultados para «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · hoy no responde';
  }

  @override
  String get catalogSearchHint => 'Buscar en este catálogo';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'En $source no hay nada que coincida con «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Buscar';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source ya está en tu lista';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total en esta pantalla',
      one: '$n de $total en esta pantalla',
    );
    return '$_temp0';
  }

  @override
  String catalogStatusCrumb(String crumb, String count) {
    return '$crumb · $count';
  }

  @override
  String catalogStatusSourceNarrowed(
    String listKind,
    String source,
    String language,
    String wayIn,
    String crumb,
    String kind,
    String query,
  ) {
    String _temp0 = intl.Intl.selectLogic(listKind, {
      'wayIn': 'elementos en $language de $source en $wayIn',
      'crumb': '$crumb · solo en $language, según el catálogo',
      'search': '$source buscó «$query» en sus $kind',
      'other': 'Un idioma, un tipo de archivo: lo dice el propio catálogo.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · el orden del propio catálogo';
  }

  @override
  String get catalogSwitcherTitle => 'Catálogos';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Página principal de $source';
  }

  @override
  String get catalogTryAgain => 'Reintentar';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visitar $source';
  }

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
  String get commonCancel => 'Cancelar';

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

  @override
  String get guidanceNextStep => 'Siguiente';

  @override
  String get guidancePreviousStep => 'Atrás';

  @override
  String get guidanceSkip => 'Omitir';

  @override
  String get helpFaq => 'Preguntas frecuentes';

  @override
  String get helpFaqNoResults => 'No se encontraron preguntas coincidentes.';

  @override
  String get helpFaqSearchHint => 'Buscar preguntas...';

  @override
  String get helpTitle => 'Ayuda';

  @override
  String get monetizationPaywallError =>
      'Algo salió mal. Por favor, inténtalo de nuevo.';

  @override
  String get monetizationPaywallPurchaseButton => 'Desbloquear';

  @override
  String get monetizationPaywallRestoreButton => 'Restaurar compra';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Bienvenido de nuevo. Todo está desbloqueado otra vez.';

  @override
  String get monetizationPaywallStoreRetry => 'Reintentar';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'No se pudieron cargar las opciones de compra. Inténtalo de nuevo.';

  @override
  String get monetizationPaywallSubscribeButton => 'Suscribirse';

  @override
  String get monetizationPaywallSubtitle => 'Una compra, tuya para siempre';

  @override
  String get monetizationPaywallTitle => 'Desbloquea todo';

  @override
  String get monetizationRestoreNotFoundToast =>
      'No se encontró ninguna compra';

  @override
  String get monetizationRestorePurchasesAction => 'Restaurar compras';

  @override
  String get monetizationRestoreSuccessToast => 'Compra restaurada';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuito';

  @override
  String get monetizationStatusLabel => 'Estado';

  @override
  String get monetizationStatusUnlocked => 'Desbloqueado';

  @override
  String get monetizationUnlockNudgeBody =>
      'Desbloquea todo con una compra única.';

  @override
  String get monetizationUnlockNudgeCta => 'Desbloquear';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ahora no';

  @override
  String get monetizationUnlockNudgeTitle => '¿Te gustó?';

  @override
  String get viewerCloseTooltip => 'Cerrar';

  @override
  String get viewerContentsTooltip => 'Índice';

  @override
  String get viewerNextSectionTooltip => 'Sección siguiente';

  @override
  String get viewerNextUnitTooltip => 'Página siguiente';

  @override
  String get viewerPreviousSectionTooltip => 'Sección anterior';

  @override
  String get viewerPreviousUnitTooltip => 'Página anterior';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Ajustes';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Página $current de $total';
  }
}
