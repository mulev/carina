// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Irish (`ga`).
class CarinaLocalizationsGa extends CarinaLocalizations {
  CarinaLocalizationsGa([String locale = 'ga']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Cuir leis mar sin féin';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Oscail \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Meaitseálann an mhír seo ceann atá i do bhailiúchán cheana féin.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Tá an mhír seo i do bhailiúchán cheana féin.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'B\'fhéidir go bhfuil an mhír seo i do bhailiúchán cheana féin.';

  @override
  String get acquisitionDuplicateSheetTitle =>
      'Tá sé i do bhailiúchán cheana féin';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Ardán nach dtacaítear leis';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Cumasaigh cead stórála sna socruithe le do thoil';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Tá cead stórála ag teastáil chun míreanna a chur leis';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Chuaigh rud éigin mícheart. Bain triail as arís.';

  @override
  String get catalogAddSourceAction => 'Cuir leis';

  @override
  String get catalogAddSourceHint => 'Seoladh';

  @override
  String get catalogAddSourceTitle => 'Cuir Catalóg Leis';

  @override
  String get catalogAddSourceUnreachable => 'Níor fhreagair an seoladh sin.';

  @override
  String get catalogAxisAuthor => 'Údar';

  @override
  String get catalogAxisLanguage => 'Teanga';

  @override
  String get catalogAxisSubject => 'Ábhar';

  @override
  String get catalogBackToFrontPage => 'Ar ais go dtí an leathanach tosaigh';

  @override
  String get catalogCancelSearch => 'Cealaigh cuardach';

  @override
  String get catalogClearSearch => 'Glan Cuardach';

  @override
  String get catalogDropKind => 'Bain an cineál';

  @override
  String get catalogDropLanguage => 'Bain an teanga';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'Tá $kind ag $source, agus tá míreanna i $language aige. Ach níl aon rud ann atá sa dá cheann.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Níl aon $kind i $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Seiceáil do cheangal agus bain triail eile as.';

  @override
  String catalogFailBusy(String source) {
    return 'Tá $source gnóthach faoi láthair.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return 'Níl $what ag $source a thuilleadh.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return 'Níor oscail $source $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return 'Iarrann $source logáil isteach nach féidir le an aip seo a thabhairt fós.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return 'D\'fhreagair $host le rud nach raibh an aip seo in ann a léamh.';
  }

  @override
  String get catalogFrontPage => 'an leathanach tosaigh';

  @override
  String get catalogGroupEverythingElse => 'Gach rud eile';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mír ar an scáileán seo. Grúpáil: $axis',
      many: '$count mír ar an scáileán seo. Grúpáil: $axis',
      few: '$count mír ar an scáileán seo. Grúpáil: $axis',
      two: '$count mír ar an scáileán seo. Grúpáil: $axis',
      one: '$count mír ar an scáileán seo. Grúpáil: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Níl aon rud i $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Tuilleadh ón gcatalóg seo';

  @override
  String get catalogMoreInformation => 'Tuilleadh eolais';

  @override
  String get catalogNothingToAcquire => 'Níl aon fhormáid íoslódála ar fáil';

  @override
  String catalogNothingToShow(String source) {
    return 'Níor fhoilsigh $source aon rud le taispeáint.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return 'Níor fhoilsigh $source é seo ach i bhformáid $format, nach féidir leis an aip seo a oscailt.';
  }

  @override
  String get catalogOtherFormats => 'Formáidí eile';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Caolaíonn an aip seo na míreanna ar an scáileán seo. Fanann an chuid eile den chatalóg mar atá.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return 'Freagraíonn $source é seo é féin, agus caolaítear an chatalóg ar fad.';
  }

  @override
  String get catalogPillAnyKind => 'Rud ar bith';

  @override
  String get catalogPillAnyLanguage => 'Gach teanga';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Cineál · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Teanga · $language';
  }

  @override
  String get catalogRemoveSource => 'Bain';

  @override
  String catalogResultsFor(String query) {
    return 'Torthaí do “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · gan freagra inniu';
  }

  @override
  String get catalogSearchHint => 'Cuardaigh an chatalóg seo';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Níl aon rud i $source a thagann le “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Cuardaigh';

  @override
  String catalogSourceAlreadySaved(String source) {
    return 'Tá $source ar do liosta cheana féin';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n as $total ar an scáileán seo',
      many: '$n as $total ar an scáileán seo',
      few: '$n as $total ar an scáileán seo',
      two: '$n as $total ar an scáileán seo',
      one: '$n as $total ar an scáileán seo',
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
      'wayIn': 'míreanna i $language ó $source i $wayIn',
      'crumb': '$crumb · i $language amháin, dar leis an gcatalóg',
      'search': 'Chuardaigh $source a $kind do “$query”',
      'other': 'Teanga amháin, cineál comhaid amháin: deir an catalóg féin é.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · ord an chatalóig féin';
  }

  @override
  String get catalogSwitcherTitle => 'Catalóga';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Leathanach baile $source';
  }

  @override
  String get catalogTryAgain => 'Bain triail eile as';

  @override
  String catalogVisitWebsite(String source) {
    return 'Tabhair cuairt ar $source';
  }

  @override
  String get collectionActionEdit => 'Cuir in eagar sonraí';

  @override
  String get collectionFabOpenActions => 'Oscail roghanna cur leis';

  @override
  String get collectionFilterAll => 'Gach';

  @override
  String get collectionOfflineMode => 'Mód as líne';

  @override
  String get collectionSearchHint => 'Cuardaigh';

  @override
  String get collectionSortTooltip => 'Sórtáil';

  @override
  String get commonCancel => 'Cealaigh';

  @override
  String get commonDownloadFailedRetry =>
      'Theip ar an íoslódáil. Tapáil faoi dhó chun triail eile a bhaint as.';

  @override
  String get commonError => 'Earráid';

  @override
  String get commonGotIt => 'Tuigim';

  @override
  String get commonLoading => 'Ag lódáil...';

  @override
  String get commonRetry => 'Athiarracht';

  @override
  String get commonUnknown => 'Anaithnid';

  @override
  String get guidanceNextStep => 'Ar aghaidh';

  @override
  String get guidancePreviousStep => 'Ar ais';

  @override
  String get guidanceSkip => 'Scipeáil';

  @override
  String get helpFaq => 'Ceisteanna coitianta';

  @override
  String get helpFaqNoResults => 'Níor aimsíodh aon cheist chomhoiriúnach.';

  @override
  String get helpFaqSearchHint => 'Cuardaigh ceisteanna...';

  @override
  String get helpTitle => 'Cabhair';

  @override
  String get monetizationPaywallError =>
      'Chuaigh rud éigin mícheart. Bain triail as arís.';

  @override
  String get monetizationPaywallPurchaseButton => 'Díghlasáil';

  @override
  String get monetizationPaywallRestoreButton => 'Athchóirigh an ceannach';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Fáilte ar ais. Tá gach rud díghlasáilte arís.';

  @override
  String get monetizationPaywallStoreRetry => 'Bain triail eile as';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Níorbh fhéidir roghanna ceannaigh a luchtú. Déan iarracht arís.';

  @override
  String get monetizationPaywallSubscribeButton => 'Liostáil';

  @override
  String get monetizationPaywallSubtitle => 'Ceannach amháin, leat go deo';

  @override
  String get monetizationPaywallTitle => 'Díghlasáil gach rud';

  @override
  String get monetizationRestoreNotFoundToast => 'Níor aimsíodh ceannachán';

  @override
  String get monetizationRestorePurchasesAction => 'Athchóirigh ceannacháin';

  @override
  String get monetizationRestoreSuccessToast => 'Ceannachán athchóirithe';

  @override
  String get monetizationSectionTitle => 'Préimiam';

  @override
  String get monetizationStatusFree => 'Saor in aisce';

  @override
  String get monetizationStatusLabel => 'Stádas';

  @override
  String get monetizationStatusUnlocked => 'Díghlasáilte';

  @override
  String get monetizationUnlockNudgeBody =>
      'Díghlasáil gach rud le ceannach aon uaire.';

  @override
  String get monetizationUnlockNudgeCta => 'Díghlasáil';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ní anois';

  @override
  String get monetizationUnlockNudgeTitle => 'Ar bhain tú taitneamh as?';

  @override
  String get viewerCloseTooltip => 'Dún';

  @override
  String get viewerContentsTooltip => 'Clár';

  @override
  String get viewerNextSectionTooltip => 'An chéad rannóg eile';

  @override
  String get viewerNextUnitTooltip => 'An chéad leathanach eile';

  @override
  String get viewerPreviousSectionTooltip => 'An rannóg roimhe';

  @override
  String get viewerPreviousUnitTooltip => 'An leathanach roimhe';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Socruithe';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Leathanach $current as $total';
  }
}
