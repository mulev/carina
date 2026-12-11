// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Welsh (`cy`).
class CarinaLocalizationsCy extends CarinaLocalizations {
  CarinaLocalizationsCy([String locale = 'cy']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Ychwanegu beth bynnag';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Agor \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Mae\'r eitem hon yn cyfateb i un sydd eisoes yn eich casgliad.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Mae\'r eitem hon eisoes yn eich casgliad.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Efallai bod yr eitem hon eisoes yn eich casgliad.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Eisoes yn eich casgliad';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Nid yw\'r platfform yn cael ei gefnogi';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Galluogwch ganiatâd storio yn y gosodiadau os gwelwch yn dda';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Mae angen caniatâd storio i ychwanegu eitemau';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Aeth rhywbeth o\'i le. Ceisiwch eto.';

  @override
  String get catalogAddSourceAction => 'Ychwanegu';

  @override
  String get catalogAddSourceHint => 'Cyfeiriad';

  @override
  String get catalogAddSourceTitle => 'Ychwanegu Catalog';

  @override
  String get catalogAddSourceUnreachable => 'Ni atebodd y cyfeiriad hwnnw.';

  @override
  String get catalogAxisAuthor => 'Awdur';

  @override
  String get catalogAxisLanguage => 'Iaith';

  @override
  String get catalogAxisSubject => 'Pwnc';

  @override
  String get catalogBackToFrontPage => 'Yn ôl i\'r dudalen flaen';

  @override
  String get catalogCancelSearch => 'Canslo chwiliad';

  @override
  String get catalogClearSearch => 'Clirio Chwiliad';

  @override
  String get catalogDropKind => 'Tynnu’r math';

  @override
  String get catalogDropLanguage => 'Tynnu’r iaith';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'Mae gan $source $kind, ac mae ganddo eitemau yn $language. Ond dim byd sy’n y ddau.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Dim $kind yn $language';
  }

  @override
  String get catalogErrorNetwork => 'Gwiriwch eich cysylltiad a cheisiwch eto.';

  @override
  String catalogFailBusy(String source) {
    return 'Mae $source yn brysur ar hyn o bryd.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return 'Nid oes gan $source $what mwyach.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return 'Wnaeth $source ddim agor $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return 'Mae $source yn gofyn am fewngofnodi na all yr ap hwn ei roi eto.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return 'Atebodd $host â rhywbeth na allai yr ap hwn ei ddarllen.';
  }

  @override
  String get catalogFrontPage => 'y dudalen flaen';

  @override
  String get catalogGroupEverythingElse => 'Popeth arall';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eitem ar y sgrin hon. Grwpio yn ôl: $axis',
      many: '$count eitem ar y sgrin hon. Grwpio yn ôl: $axis',
      few: '$count eitem ar y sgrin hon. Grwpio yn ôl: $axis',
      two: '$count eitem ar y sgrin hon. Grwpio yn ôl: $axis',
      one: '$count eitem ar y sgrin hon. Grwpio yn ôl: $axis',
      zero: 'Dim eitemau ar y sgrin hon. Grwpio yn ôl: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Does dim byd yn $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Rhagor o\'r catalog hwn';

  @override
  String get catalogMoreInformation => 'Rhagor o wybodaeth';

  @override
  String get catalogNothingToAcquire => 'Dim fformatau lawrlwytho ar gael';

  @override
  String catalogNothingToShow(String source) {
    return 'Nid yw $source wedi cyhoeddi dim i\'w ddangos.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return 'Dim ond ar ffurf $format y cyhoeddodd $source hwn, ac ni all yr ap hwn ei agor.';
  }

  @override
  String get catalogOtherFormats => 'Fformatau eraill';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Mae\'r ap hwn yn culhau\'r eitemau ar y sgrin hon. Mae gweddill y catalog heb ei newid.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return 'Mae $source yn ateb hyn ei hun, felly caiff y catalog cyfan ei gulhau.';
  }

  @override
  String get catalogPillAnyKind => 'Unrhyw beth';

  @override
  String get catalogPillAnyLanguage => 'Unrhyw iaith';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Math · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Iaith · $language';
  }

  @override
  String get catalogRemoveSource => 'Tynnu';

  @override
  String catalogResultsFor(String query) {
    return 'Canlyniadau am “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · ddim yn ateb heddiw';
  }

  @override
  String get catalogSearchHint => 'Chwilio\'r catalog hwn';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Nid oes dim yn $source yn cyfateb i “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Chwilio';

  @override
  String catalogSourceAlreadySaved(String source) {
    return 'Mae $source eisoes yn eich rhestr';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n o\'r $total ar y sgrin hon',
      many: '$n o\'r $total ar y sgrin hon',
      few: '$n o\'r $total ar y sgrin hon',
      two: '$n o\'r $total ar y sgrin hon',
      one: '$n o\'r $total ar y sgrin hon',
      zero: '$n o\'r $total ar y sgrin hon',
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
      'wayIn': 'eitemau yn $language gan $source yn $wayIn',
      'crumb': '$crumb · yn $language yn unig, yn ôl y catalog',
      'search': 'Chwiliodd $source ei $kind am “$query”',
      'other':
          'Un iaith, un math o ffeil: mae\'r catalog ei hun yn dweud hynny.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · trefn y catalog ei hun';
  }

  @override
  String get catalogSwitcherTitle => 'Catalogau';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Tudalen flaen $source';
  }

  @override
  String get catalogTryAgain => 'Rhowch gynnig arall';

  @override
  String catalogVisitWebsite(String source) {
    return 'Ymweld â $source';
  }

  @override
  String get collectionActionEdit => 'Golygu manylion';

  @override
  String get collectionFabOpenActions => 'Agor opsiynau ychwanegu';

  @override
  String get collectionFilterAll => 'Pob';

  @override
  String get collectionOfflineMode => 'Modd oddi ar-lein';

  @override
  String get collectionSearchHint => 'Chwilio';

  @override
  String get collectionSortTooltip => 'Trefnu';

  @override
  String get commonCancel => 'Canslo';

  @override
  String get commonDownloadFailedRetry =>
      'Methodd y llwytho i lawr. Tapiwch ddwywaith i ailgeisio.';

  @override
  String get commonError => 'Gwall';

  @override
  String get commonGotIt => 'Iawn';

  @override
  String get commonLoading => 'Yn llwytho...';

  @override
  String get commonRetry => 'Ceisio eto';

  @override
  String get commonUnknown => 'Anhysbys';

  @override
  String get guidanceNextStep => 'Nesaf';

  @override
  String get guidancePreviousStep => 'Yn ôl';

  @override
  String get guidanceSkip => 'Hepgor';

  @override
  String get helpFaq => 'Cwestiynau cyffredin';

  @override
  String get helpFaqNoResults => 'Ni ddaethpwyd o hyd i gwestiynau cyfatebol.';

  @override
  String get helpFaqSearchHint => 'Chwilio cwestiynau...';

  @override
  String get helpTitle => 'Cymorth';

  @override
  String get monetizationPaywallError => 'Aeth rhywbeth o\'i le. Ceisiwch eto.';

  @override
  String get monetizationPaywallPurchaseButton => 'Datgloi';

  @override
  String get monetizationPaywallRestoreButton => 'Adfer pryniant';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Croeso yn ôl. Mae popeth ar agor eto.';

  @override
  String get monetizationPaywallStoreRetry => 'Rhowch gynnig arall';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Methu llwytho opsiynau prynu. Rhowch gynnig arall arni.';

  @override
  String get monetizationPaywallSubscribeButton => 'Tanysgrifio';

  @override
  String get monetizationPaywallSubtitle => 'Un pryniant, eich un chi am byth';

  @override
  String get monetizationPaywallTitle => 'Datglowch bopeth';

  @override
  String get monetizationRestoreNotFoundToast => 'Dim pryniant wedi\'i ganfod';

  @override
  String get monetizationRestorePurchasesAction => 'Adfer pryniannau';

  @override
  String get monetizationRestoreSuccessToast => 'Pryniant wedi\'i adfer';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Am ddim';

  @override
  String get monetizationStatusLabel => 'Statws';

  @override
  String get monetizationStatusUnlocked => 'Wedi\'i ddatgloi';

  @override
  String get monetizationUnlockNudgeBody =>
      'Datglowch bopeth gydag un pryniant.';

  @override
  String get monetizationUnlockNudgeCta => 'Datgloi';

  @override
  String get monetizationUnlockNudgeDismiss => 'Nid nawr';

  @override
  String get monetizationUnlockNudgeTitle => 'Wnaethoch chi fwynhau?';

  @override
  String get viewerCloseTooltip => 'Cau';

  @override
  String get viewerContentsTooltip => 'Cynnwys';

  @override
  String get viewerNextSectionTooltip => 'Adran nesaf';

  @override
  String get viewerNextUnitTooltip => 'Tudalen nesaf';

  @override
  String get viewerPreviousSectionTooltip => 'Adran flaenorol';

  @override
  String get viewerPreviousUnitTooltip => 'Tudalen flaenorol';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Gosodiadau';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Tudalen $current o $total';
  }
}
