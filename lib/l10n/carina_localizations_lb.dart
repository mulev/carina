// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Luxembourgish Letzeburgesch (`lb`).
class CarinaLocalizationsLb extends CarinaLocalizations {
  CarinaLocalizationsLb([String locale = 'lb']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Aweideren';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '\"$title\" opmaachen';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dëst Element entsprécht engem deen scho an Ärer Sammlung ass.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dëst Element ass schon an Ärer Sammlung.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dëst Element ass vläicht schon an Ärer Sammlung.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Scho an Ärer Sammlung';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plattform net ënnerstëtzt';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Aktivéiert d\'Späichererlabnis an de Astellungen';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Späichererlabnis ass néideg fir Elementer dobäizesëtzen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Eppes ass schief gaangen. Wann ech glift nees probéieren.';

  @override
  String get catalogAddSourceAction => 'Dobäisetzen';

  @override
  String get catalogAddSourceHint => 'Adress';

  @override
  String get catalogAddSourceTitle => 'Katalog dobäisetzen';

  @override
  String get catalogAddSourceUnreachable => 'Dës Adress huet net geäntwert.';

  @override
  String get catalogAxisAuthor => 'Auteur';

  @override
  String get catalogAxisLanguage => 'Sprooch';

  @override
  String get catalogAxisSubject => 'Thema';

  @override
  String get catalogBackToFrontPage => 'Zréck op d\'Startsäit';

  @override
  String get catalogCancelSearch => 'Sich ofbriechen';

  @override
  String get catalogClearSearch => 'Sich läschen';

  @override
  String get catalogDropKind => 'Zort ewechhuelen';

  @override
  String get catalogDropLanguage => 'Sprooch ewechhuelen';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source huet $kind, an et huet Elementer op $language. Mee näischt wat béides ass.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Keng $kind op $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Iwwerpréift Är Verbindung a probéiert nach emol.';

  @override
  String catalogFailBusy(String source) {
    return '$source ass elo grad beschäftegt.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source huet $what net méi.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source huet $what net opgemaach.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source freet no enger Umeldung, déi dës App nach net ka ginn.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host huet eppes geäntwert, wat dës App net liese konnt.';
  }

  @override
  String get catalogFrontPage => 'd\'Startsäit';

  @override
  String get catalogGroupEverythingElse => 'Alles anescht';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elementer op dësem Écran, no $axis',
      one: '$count Element op dësem Écran, no $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'An $crumb ass näischt.';
  }

  @override
  String get catalogMoreFromSource => 'Méi aus dësem Katalog';

  @override
  String get catalogMoreInformation => 'Méi Informatiounen';

  @override
  String get catalogNothingToAcquire => 'Keng Erofluede-Formate disponibel';

  @override
  String catalogNothingToShow(String source) {
    return '$source huet näischt verëffentlecht fir ze weisen.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source huet dëst nëmmen als $format verëffentlecht, an dëse Format kann dës App net opmaachen.';
  }

  @override
  String get catalogOtherFormats => 'Aner Formater';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Dës App grenzt just d\'Elementer op dësem Ecran an. De Rescht vum Katalog bleift onverännert.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source beäntwert dat selwer, dofir gëtt de ganze Katalog agegrenzt.';
  }

  @override
  String get catalogPillAnyKind => 'Alles';

  @override
  String get catalogPillAnyLanguage => 'All Sproochen';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Aart · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Sprooch · $language';
  }

  @override
  String get catalogRemoveSource => 'Ewechhuelen';

  @override
  String catalogResultsFor(String query) {
    return 'Resultater fir „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · äntwert haut net';
  }

  @override
  String get catalogSearchHint => 'An dësem Katalog sichen';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'An $source gëtt et näischt zu „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Sichen';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source ass schonn an Ärer Lëscht';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n vun $total op dësem Ecran',
      one: '$n vun $total op dësem Ecran',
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
      'wayIn': 'Elementer op $language vum $source am $wayIn',
      'crumb': '$crumb · nëmmen op $language, laut Katalog',
      'search': '$source huet seng $kind no „$query“ duerchsicht',
      'other': 'Eng Sprooch, een Dateityp: dat seet de Katalog selwer.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · d\'Reiefolleg vum Katalog selwer';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogen';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Startsäit vu $source';
  }

  @override
  String get catalogTryAgain => 'Nach eng Kéier probéieren';

  @override
  String catalogVisitWebsite(String source) {
    return '$source besichen';
  }

  @override
  String get collectionActionEdit => 'Detailer änneren';

  @override
  String get collectionFabOpenActions => 'Dobäisetz-Optiounen opmaachen';

  @override
  String get collectionFilterAll => 'All';

  @override
  String get collectionOfflineMode => 'Offline-Modus';

  @override
  String get collectionSearchHint => 'Sichen';

  @override
  String get collectionSortTooltip => 'Zortéieren';

  @override
  String get commonCancel => 'Ofbriechen';

  @override
  String get commonDownloadFailedRetry =>
      'Download feelgeschloen. Zweemol tippen fir et nach eng Kéier ze probéieren.';

  @override
  String get commonError => 'Feeler';

  @override
  String get commonGotIt => 'Verstanen';

  @override
  String get commonLoading => 'Lueden...';

  @override
  String get commonRetry => 'Nach eng Kéier probéieren';

  @override
  String get commonUnknown => 'Onbekannt';

  @override
  String get guidanceNextStep => 'Weider';

  @override
  String get guidancePreviousStep => 'Zréck';

  @override
  String get guidanceSkip => 'Iwwersprangen';

  @override
  String get helpFaq => 'Dacks gestallte Froen';

  @override
  String get helpFaqNoResults => 'Keng passend Froe fonnt.';

  @override
  String get helpFaqSearchHint => 'Froen sichen...';

  @override
  String get helpTitle => 'Hëllef';

  @override
  String get monetizationPaywallError =>
      'Eppes ass schief gaangen. Wann ech glift nees probéieren.';

  @override
  String get monetizationPaywallPurchaseButton => 'Fräischalten';

  @override
  String get monetizationPaywallRestoreButton => 'Kaf widderherstellen';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Wëllkomm zréck. Alles ass erëm fräigeschalt.';

  @override
  String get monetizationPaywallStoreRetry => 'Nach eng Kéier probéieren';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Kafoptiounen konnten net gelueden ginn. Probéiert w.e.g. nach eng Kéier.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonnéieren';

  @override
  String get monetizationPaywallSubtitle => 'Eemol kafen, fir ëmmer ären';

  @override
  String get monetizationPaywallTitle => 'Alles fräischalten';

  @override
  String get monetizationRestoreNotFoundToast => 'Kee Kaf fonnt';

  @override
  String get monetizationRestorePurchasesAction => 'Käschen erëmstellen';

  @override
  String get monetizationRestoreSuccessToast => 'Kaf erëmgestallt';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratis';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Fräigeschalt';

  @override
  String get monetizationUnlockNudgeBody =>
      'Schalt alles mat engem eemolege Kaf fräi.';

  @override
  String get monetizationUnlockNudgeCta => 'Fräischalten';

  @override
  String get monetizationUnlockNudgeDismiss => 'Net elo';

  @override
  String get monetizationUnlockNudgeTitle => 'Huet et Iech gefalen?';

  @override
  String get viewerCloseTooltip => 'Zoumaachen';

  @override
  String get viewerContentsTooltip => 'Inhalt';

  @override
  String get viewerNextSectionTooltip => 'Nächst Sektioun';

  @override
  String get viewerNextUnitTooltip => 'Nächst Säit';

  @override
  String get viewerPreviousSectionTooltip => 'Vireg Sektioun';

  @override
  String get viewerPreviousUnitTooltip => 'Virecht Säit';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Astellungen';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Säit $current vun $total';
  }
}
