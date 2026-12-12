// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Basque (`eu`).
class CarinaLocalizationsEu extends CarinaLocalizations {
  CarinaLocalizationsEu([String locale = 'eu']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Gehitu hala ere';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Ireki \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Elementu hau zure bilduman dagoen batekin bat dator.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Elementu hau dagoeneko zure bilduman dago.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Elementu hau agian dagoeneko zure bilduman dago.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Dagoeneko zure bilduman dago';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plataforma ez da onartzen';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Mesedez gaitu biltegiratze baimena ezarpenetan';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Biltegiratze baimena behar da elementuak gehitzeko';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Zerbait oker joan da. Mesedez saiatu berriro.';

  @override
  String get catalogAddSourceAction => 'Gehitu';

  @override
  String get catalogAddSourceHint => 'Helbidea';

  @override
  String get catalogAddSourceTitle => 'Gehitu Katalogoa';

  @override
  String get catalogAddSourceUnreachable => 'Helbide horrek ez du erantzun.';

  @override
  String get catalogAxisAuthor => 'Egilea';

  @override
  String get catalogAxisLanguage => 'Hizkuntza';

  @override
  String get catalogAxisSubject => 'Gaia';

  @override
  String get catalogBackToFrontPage => 'Itzuli hasierako orrira';

  @override
  String get catalogCancelSearch => 'Utzi bilaketa';

  @override
  String get catalogClearSearch => 'Garbitu bilaketa';

  @override
  String get catalogDropKind => 'Kendu mota';

  @override
  String get catalogDropLanguage => 'Kendu hizkuntza';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source katalogoak $kind ditu, eta $language hizkuntzako elementuak ere bai. Baina ez dago biak batera denik.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Ez dago $kind $language hizkuntzan';
  }

  @override
  String get catalogErrorNetwork => 'Egiaztatu konexioa eta saiatu berriro.';

  @override
  String catalogFailBusy(String source) {
    return '$source lanpetuta dago orain.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source(e)k ez du jada $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source(e)k ez du ireki $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source(e)k saio-hasiera eskatzen du, eta aplikazio honek ezin du oraindik eman.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host(e)k aplikazio honek irakurri ezin duen zerbait erantzun du.';
  }

  @override
  String get catalogFrontPage => 'hasierako orria';

  @override
  String get catalogGroupEverythingElse => 'Gainerako guztia';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementu pantaila honetan. Multzokatzea: $axis',
      one: 'Elementu $count pantaila honetan. Multzokatzea: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb hutsik dago.';
  }

  @override
  String get catalogMoreFromSource => 'Katalogo honetako gehiago';

  @override
  String get catalogMoreInformation => 'Informazio gehiago';

  @override
  String get catalogNothingToAcquire =>
      'Ez dago deskarga formaturik erabilgarri';

  @override
  String catalogNothingToShow(String source) {
    return '$source(e)k ez du ezer argitaratu erakusteko.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source(e)k hau $format formatuan baino ez du argitaratu, eta aplikazio honek ezin du formatu hori ireki.';
  }

  @override
  String get catalogOtherFormats => 'Beste formatu batzuk';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Aplikazio honek pantaila honetako elementuak murrizten ditu. Gainerako katalogoa ez da aldatzen.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source katalogoak berak erantzuten du hori, eta katalogo osoa murrizten da.';
  }

  @override
  String get catalogPillAnyKind => 'Edozer';

  @override
  String get catalogPillAnyLanguage => 'Edozein hizkuntza';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Mota · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Hizkuntza · $language';
  }

  @override
  String get catalogRemoveSource => 'Kendu';

  @override
  String catalogResultsFor(String query) {
    return 'Emaitzak «$query» bilaketarako';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · gaur ez du erantzuten';
  }

  @override
  String get catalogSearchHint => 'Bilatu katalogo honetan';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$source katalogoan ez dago «$query» bilaketarekin bat datorrenik.';
  }

  @override
  String get catalogSearchTooltip => 'Bilatu';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source dagoeneko zure zerrendan dago';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$total(e)tik $n pantaila honetan',
      one: '$total(e)tik $n pantaila honetan',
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
      'wayIn': '$source katalogoko $language elementuak $wayIn atalean',
      'crumb': '$crumb · $language hutsean, katalogoaren arabera',
      'search': '$source(e)k «$query» bilatu du bere $kind artean',
      'other': 'Hizkuntza bat, fitxategi mota bat: katalogoak berak dio.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · katalogoaren beraren ordena';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogoak';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source hasierako orria';
  }

  @override
  String get catalogTryAgain => 'Saiatu berriro';

  @override
  String catalogVisitWebsite(String source) {
    return 'Bisitatu $source';
  }

  @override
  String get collectionActionEdit => 'Xehetasunak editatu';

  @override
  String get collectionFabOpenActions => 'Ireki gehitzeko aukerak';

  @override
  String get collectionFilterAll => 'Guztiak';

  @override
  String get collectionOfflineMode => 'Lineaz kanpoko';

  @override
  String get collectionSearchHint => 'Bilatu';

  @override
  String get collectionSortTooltip => 'Ordenatu';

  @override
  String get commonCancel => 'Utzi';

  @override
  String get commonDownloadFailedRetry =>
      'Deskargak huts egin du. Sakatu bi aldiz berriro saiatzeko.';

  @override
  String get commonError => 'Errorea';

  @override
  String get commonGotIt => 'Ados';

  @override
  String get commonLoading => 'Kargatzen...';

  @override
  String get commonRetry => 'Saiatu berriro';

  @override
  String get commonUnknown => 'Ezezaguna';

  @override
  String get guidanceNextStep => 'Hurrengoa';

  @override
  String get guidancePreviousStep => 'Atzera';

  @override
  String get guidanceSkip => 'Saltatu';

  @override
  String get helpFaq => 'Ohiko galderak';

  @override
  String get helpFaqNoResults => 'Ez da galdera bat datorrik aurkitu.';

  @override
  String get helpFaqSearchHint => 'Bilatu galderak...';

  @override
  String get helpTitle => 'Laguntza';

  @override
  String get monetizationPaywallError =>
      'Zerbait oker joan da. Mesedez saiatu berriro.';

  @override
  String get monetizationPaywallPurchaseButton => 'Desblokeatu';

  @override
  String get monetizationPaywallRestoreButton => 'Berrezarri erosketa';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Ongi etorri berriro. Dena desblokeatuta dago berriz.';

  @override
  String get monetizationPaywallStoreRetry => 'Saiatu berriro';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Ezin izan dira erosketa-aukerak kargatu. Saiatu berriro.';

  @override
  String get monetizationPaywallSubscribeButton => 'Harpidetu';

  @override
  String get monetizationPaywallSubtitle => 'Erosketa bakarra, betiko zurea';

  @override
  String get monetizationPaywallTitle => 'Desblokeatu dena';

  @override
  String get monetizationRestoreNotFoundToast => 'Ez da erosketarik aurkitu';

  @override
  String get monetizationRestorePurchasesAction => 'Berreskuratu erosketak';

  @override
  String get monetizationRestoreSuccessToast => 'Erosketa berreskuratua';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Doan';

  @override
  String get monetizationStatusLabel => 'Egoera';

  @override
  String get monetizationStatusUnlocked => 'Desblokeatua';

  @override
  String get monetizationUnlockNudgeBody =>
      'Desblokeatu dena erosketa bakar batekin.';

  @override
  String get monetizationUnlockNudgeCta => 'Desblokeatu';

  @override
  String get monetizationUnlockNudgeDismiss => 'Orain ez';

  @override
  String get monetizationUnlockNudgeTitle => 'Gustatu al zaizu?';

  @override
  String get viewerCloseTooltip => 'Itxi';

  @override
  String get viewerContentsTooltip => 'Aurkibidea';

  @override
  String get viewerNextSectionTooltip => 'Hurrengo atala';

  @override
  String get viewerNextUnitTooltip => 'Hurrengo orrialdea';

  @override
  String get viewerPreviousSectionTooltip => 'Aurreko atala';

  @override
  String get viewerPreviousUnitTooltip => 'Aurreko orrialdea';

  @override
  String viewerProgressPercent(int percent) {
    return '% $percent';
  }

  @override
  String get viewerSettingsTooltip => 'Ezarpenak';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$current. orrialdea ${total}tik';
  }
}
