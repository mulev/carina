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
  String get catalogAddSourceAction => 'Afegeix';

  @override
  String get catalogAddSourceHint => 'Adreça';

  @override
  String get catalogAddSourceTitle => 'Afegeix catàleg';

  @override
  String get catalogAddSourceUnreachable => 'Aquesta adreça no ha respost.';

  @override
  String get catalogAxisAuthor => 'Autoria';

  @override
  String get catalogAxisLanguage => 'Idioma';

  @override
  String get catalogAxisSubject => 'Tema';

  @override
  String get catalogBackToFrontPage => 'Torna a la pàgina d\'inici';

  @override
  String get catalogCancelSearch => 'Cancel·la la cerca';

  @override
  String get catalogClearSearch => 'Esborra la cerca';

  @override
  String get catalogDropKind => 'Treu el tipus';

  @override
  String get catalogDropLanguage => 'Treu l’idioma';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source té $kind i té elements en $language. Però res que sigui les dues coses.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'No hi ha $kind en $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Comproveu la connexió i torneu-ho a provar.';

  @override
  String catalogFailBusy(String source) {
    return '$source està ocupat ara mateix.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source ja no té $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source no ha obert $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source demana un inici de sessió que aquesta aplicació encara no pot fer.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host ha respost amb una cosa que aquesta aplicació no ha pogut llegir.';
  }

  @override
  String get catalogFrontPage => 'la pàgina d\'inici';

  @override
  String get catalogGroupEverythingElse => 'La resta';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elements en aquesta pantalla, per $axis',
      one: '$count element en aquesta pantalla, per $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'No hi ha res a $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Més d\'aquest catàleg';

  @override
  String get catalogMoreInformation => 'Més informació';

  @override
  String get catalogNothingToAcquire =>
      'No hi ha formats de descàrrega disponibles';

  @override
  String catalogNothingToShow(String source) {
    return '$source no ha publicat res per mostrar.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source ha publicat això només en format $format, que aquesta aplicació no pot obrir.';
  }

  @override
  String get catalogOtherFormats => 'Altres formats';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Aquesta aplicació filtra els elements d\'aquesta pantalla. La resta del catàleg no canvia.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source ho respon pel seu compte, així que es filtra tot el catàleg.';
  }

  @override
  String get catalogPillAnyKind => 'Qualsevol cosa';

  @override
  String get catalogPillAnyLanguage => 'Qualsevol idioma';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tipus · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Idioma · $language';
  }

  @override
  String get catalogRemoveSource => 'Elimina';

  @override
  String catalogResultsFor(String query) {
    return 'Resultats per a «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · avui no respon';
  }

  @override
  String get catalogSearchHint => 'Cerca en aquest catàleg';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'A $source no hi ha res que coincideixi amb «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Cerca';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source ja és a la teva llista';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total en aquesta pantalla',
      one: '$n de $total en aquesta pantalla',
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
      'wayIn': 'elements en $language de $source a $wayIn',
      'crumb': '$crumb · només en $language, segons el catàleg',
      'search': '$source ha cercat «$query» als seus $kind',
      'other': 'Una llengua, un tipus de fitxer: ho diu el mateix catàleg.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · l\'ordre del mateix catàleg';
  }

  @override
  String get catalogSwitcherTitle => 'Catàlegs';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Pàgina d\'inici de $source';
  }

  @override
  String get catalogTryAgain => 'Torna-ho a provar';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visita $source';
  }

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
  String get commonCancel => 'Cancel·la';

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

  @override
  String get guidanceNextStep => 'Següent';

  @override
  String get guidancePreviousStep => 'Enrere';

  @override
  String get guidanceSkip => 'Omet';

  @override
  String get helpFaq => 'Preguntes freqüents';

  @override
  String get helpFaqNoResults => 'No s\'han trobat preguntes coincidents.';

  @override
  String get helpFaqSearchHint => 'Cerca preguntes...';

  @override
  String get helpTitle => 'Ajuda';

  @override
  String get monetizationPaywallError =>
      'Alguna cosa ha anat malament. Torna-ho a intentar.';

  @override
  String get monetizationPaywallPurchaseButton => 'Desbloqueja';

  @override
  String get monetizationPaywallRestoreButton => 'Restaurar compra';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Benvingut de nou. Tot torna a estar desbloquejat.';

  @override
  String get monetizationPaywallStoreRetry => 'Torna-ho a provar';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'No s\'han pogut carregar les opcions de compra. Torneu-ho a provar.';

  @override
  String get monetizationPaywallSubscribeButton => 'Subscriu-t\'hi';

  @override
  String get monetizationPaywallSubtitle => 'Una compra, teva per sempre';

  @override
  String get monetizationPaywallTitle => 'Desbloqueja-ho tot';

  @override
  String get monetizationRestoreNotFoundToast => 'No s\'ha trobat cap compra';

  @override
  String get monetizationRestorePurchasesAction => 'Restaura les compres';

  @override
  String get monetizationRestoreSuccessToast => 'Compra restaurada';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuït';

  @override
  String get monetizationStatusLabel => 'Estat';

  @override
  String get monetizationStatusUnlocked => 'Desbloquejat';

  @override
  String get monetizationUnlockNudgeBody =>
      'Desbloqueja-ho tot amb una compra única.';

  @override
  String get monetizationUnlockNudgeCta => 'Desbloqueja';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ara no';

  @override
  String get monetizationUnlockNudgeTitle => 'T\'ha agradat?';

  @override
  String get viewerCloseTooltip => 'Tanca';

  @override
  String get viewerContentsTooltip => 'Continguts';

  @override
  String get viewerNextSectionTooltip => 'Secció següent';

  @override
  String get viewerNextUnitTooltip => 'Pàgina següent';

  @override
  String get viewerPreviousSectionTooltip => 'Secció anterior';

  @override
  String get viewerPreviousUnitTooltip => 'Pàgina anterior';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Configuració';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Pàgina $current de $total';
  }
}
