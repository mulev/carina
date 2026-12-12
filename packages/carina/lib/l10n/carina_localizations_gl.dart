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
  String get catalogAddSourceAction => 'Engadir';

  @override
  String get catalogAddSourceHint => 'Enderezo';

  @override
  String get catalogAddSourceTitle => 'Engadir catálogo';

  @override
  String get catalogAddSourceUnreachable => 'Ese enderezo non respondeu.';

  @override
  String get catalogAxisAuthor => 'Autoría';

  @override
  String get catalogAxisLanguage => 'Idioma';

  @override
  String get catalogAxisSubject => 'Tema';

  @override
  String get catalogBackToFrontPage => 'Volver á páxina de inicio';

  @override
  String get catalogCancelSearch => 'Cancelar busca';

  @override
  String get catalogClearSearch => 'Borrar busca';

  @override
  String get catalogDropKind => 'Quitar o tipo';

  @override
  String get catalogDropLanguage => 'Quitar o idioma';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source ten $kind e ten elementos en $language. Pero nada que sexa as dúas cousas.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Non hai $kind en $language';
  }

  @override
  String get catalogErrorNetwork => 'Comproba a túa conexión e téntao de novo.';

  @override
  String catalogFailBusy(String source) {
    return '$source está ocupado agora mesmo.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source xa non ten $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source non abriu $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source pide un inicio de sesión que esta aplicación aínda non pode dar.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host respondeu con algo que esta aplicación non puido ler.';
  }

  @override
  String get catalogFrontPage => 'a páxina de inicio';

  @override
  String get catalogGroupEverythingElse => 'Todo o demais';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos nesta pantalla, por $axis',
      one: '$count elemento nesta pantalla, por $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Non hai nada en $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Máis deste catálogo';

  @override
  String get catalogMoreInformation => 'Máis información';

  @override
  String get catalogNothingToAcquire =>
      'Non hai formatos de descarga dispoñibles';

  @override
  String catalogNothingToShow(String source) {
    return '$source non publicou nada que amosar.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source só publicou isto en formato $format, que esta aplicación non pode abrir.';
  }

  @override
  String get catalogOtherFormats => 'Outros formatos';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Esta aplicación filtra os elementos desta pantalla. O resto do catálogo non cambia.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source responde a isto por si mesmo, así que se filtra todo o catálogo.';
  }

  @override
  String get catalogPillAnyKind => 'Calquera cousa';

  @override
  String get catalogPillAnyLanguage => 'Calquera idioma';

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
    return '$host · hoxe non responde';
  }

  @override
  String get catalogSearchHint => 'Buscar neste catálogo';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'En $source non hai nada que coincida con «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Buscar';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source xa está na túa lista';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total nesta pantalla',
      one: '$n de $total nesta pantalla',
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
      'crumb': '$crumb · só en $language, segundo o catálogo',
      'search': '$source buscou «$query» nos seus $kind',
      'other': 'Unha lingua, un tipo de ficheiro: dío o propio catálogo.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · a orde do propio catálogo';
  }

  @override
  String get catalogSwitcherTitle => 'Catálogos';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Páxina principal de $source';
  }

  @override
  String get catalogTryAgain => 'Tentar de novo';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visitar $source';
  }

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
  String get commonCancel => 'Cancelar';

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

  @override
  String get guidanceNextStep => 'Seguinte';

  @override
  String get guidancePreviousStep => 'Atrás';

  @override
  String get guidanceSkip => 'Omitir';

  @override
  String get helpFaq => 'Preguntas frecuentes';

  @override
  String get helpFaqNoResults => 'Non se atoparon preguntas coincidentes.';

  @override
  String get helpFaqSearchHint => 'Buscar preguntas...';

  @override
  String get helpTitle => 'Axuda';

  @override
  String get monetizationPaywallError =>
      'Algo foi mal. Por favor, téntao de novo.';

  @override
  String get monetizationPaywallPurchaseButton => 'Desbloquear';

  @override
  String get monetizationPaywallRestoreButton => 'Restaurar compra';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Benvido de novo. Todo está desbloqueado outra vez.';

  @override
  String get monetizationPaywallStoreRetry => 'Tentar de novo';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Non se puideron cargar as opcións de compra. Téntao de novo.';

  @override
  String get monetizationPaywallSubscribeButton => 'Subscribirse';

  @override
  String get monetizationPaywallSubtitle => 'Unha compra, túa para sempre';

  @override
  String get monetizationPaywallTitle => 'Desbloquea todo';

  @override
  String get monetizationRestoreNotFoundToast =>
      'Non se atopou ningunha compra';

  @override
  String get monetizationRestorePurchasesAction => 'Restaurar compras';

  @override
  String get monetizationRestoreSuccessToast => 'Compra restaurada';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuíto';

  @override
  String get monetizationStatusLabel => 'Estado';

  @override
  String get monetizationStatusUnlocked => 'Desbloqueado';

  @override
  String get monetizationUnlockNudgeBody =>
      'Desbloquea todo cunha compra única.';

  @override
  String get monetizationUnlockNudgeCta => 'Desbloquear';

  @override
  String get monetizationUnlockNudgeDismiss => 'Agora non';

  @override
  String get monetizationUnlockNudgeTitle => 'Gustouche?';

  @override
  String get viewerCloseTooltip => 'Pechar';

  @override
  String get viewerContentsTooltip => 'Contidos';

  @override
  String get viewerNextSectionTooltip => 'Sección seguinte';

  @override
  String get viewerNextUnitTooltip => 'Páxina seguinte';

  @override
  String get viewerPreviousSectionTooltip => 'Sección anterior';

  @override
  String get viewerPreviousUnitTooltip => 'Páxina anterior';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Configuración';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Páxina $current de $total';
  }
}
