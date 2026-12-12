// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Icelandic (`is`).
class CarinaLocalizationsIs extends CarinaLocalizations {
  CarinaLocalizationsIs([String locale = 'is']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Bæta við engu að síður';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Opna \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Þetta atriði samsvarar einu sem þegar er í safninu þínu.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Þetta atriði er þegar í safninu þínu.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Þetta atriði gæti þegar verið í safninu þínu.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Þegar í safninu þínu';

  @override
  String get acquisitionPermissionPlatformNotSupported => 'Kerfi ekki stutt';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Virkjaðu geymsluheimild í stillingum';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Geymsluheimild er nauðsynleg til að bæta við atriðum';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Eitthvað fór úrskeiðis. Reyndu aftur.';

  @override
  String get catalogAddSourceAction => 'Bæta við';

  @override
  String get catalogAddSourceHint => 'Vistfang';

  @override
  String get catalogAddSourceTitle => 'Bæta við katalógi';

  @override
  String get catalogAddSourceUnreachable => 'Þetta vistfang svaraði ekki.';

  @override
  String get catalogAxisAuthor => 'Höfundur';

  @override
  String get catalogAxisLanguage => 'Tungumál';

  @override
  String get catalogAxisSubject => 'Efni';

  @override
  String get catalogBackToFrontPage => 'Aftur á forsíðuna';

  @override
  String get catalogCancelSearch => 'Hætta við leit';

  @override
  String get catalogClearSearch => 'Hreinsa leit';

  @override
  String get catalogDropKind => 'Fjarlægja tegundina';

  @override
  String get catalogDropLanguage => 'Fjarlægja tungumálið';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source er með $kind og atriði á $language. En ekkert sem er hvort tveggja.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Engin $kind á $language';
  }

  @override
  String get catalogErrorNetwork => 'Athugaðu tenginguna og reyndu aftur.';

  @override
  String catalogFailBusy(String source) {
    return '$source er upptekinn núna.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source býður ekki lengur $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source opnaði ekki $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source biður um innskráningu sem þetta forrit getur ekki veitt enn.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host svaraði með einhverju sem þetta forrit gat ekki lesið.';
  }

  @override
  String get catalogFrontPage => 'forsíðuna';

  @override
  String get catalogGroupEverythingElse => 'Allt annað';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atriði á þessum skjá. Flokkun: $axis',
      one: '$count atriði á þessum skjá. Flokkun: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Það er ekkert í $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Meira úr þessari skrá';

  @override
  String get catalogMoreInformation => 'Nánari upplýsingar';

  @override
  String get catalogNothingToAcquire => 'Engin niðurhalssniðin tiltæk';

  @override
  String catalogNothingToShow(String source) {
    return '$source gaf ekkert út til að sýna.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source gaf þetta aðeins út á sniðinu $format, sem þetta forrit getur ekki opnað.';
  }

  @override
  String get catalogOtherFormats => 'Önnur snið';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Þetta forrit þrengir aðeins atriðin á þessum skjá. Afgangur safnsins er óbreyttur.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source svarar þessu sjálft, svo allt safnið þrengist.';
  }

  @override
  String get catalogPillAnyKind => 'Allt';

  @override
  String get catalogPillAnyLanguage => 'Öll tungumál';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tegund · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Tungumál · $language';
  }

  @override
  String get catalogRemoveSource => 'Fjarlægja';

  @override
  String catalogResultsFor(String query) {
    return 'Niðurstöður fyrir „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · svarar ekki í dag';
  }

  @override
  String get catalogSearchHint => 'Leita í þessari skrá';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Ekkert í $source passar við „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Leita';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source er þegar á listanum þínum';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n af $total á þessum skjá',
      one: '$n af $total á þessum skjá',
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
      'wayIn': 'atriði á $language frá $source í $wayIn',
      'crumb': '$crumb · aðeins á $language, samkvæmt skránni',
      'search': '$source leitaði að „$query“ í $kind sínum',
      'other': 'Eitt tungumál, ein skráargerð: skráin segir það sjálf.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · röð skrárinnar sjálfrar';
  }

  @override
  String get catalogSwitcherTitle => 'Safnskrár';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Forsíða $source';
  }

  @override
  String get catalogTryAgain => 'Reyna aftur';

  @override
  String catalogVisitWebsite(String source) {
    return 'Heimsækja $source';
  }

  @override
  String get collectionActionEdit => 'Breyta upplýsingum';

  @override
  String get collectionFabOpenActions => 'Opna bætivalmynd';

  @override
  String get collectionFilterAll => 'Allt';

  @override
  String get collectionOfflineMode => 'Offline-hamur';

  @override
  String get collectionSearchHint => 'Leita';

  @override
  String get collectionSortTooltip => 'Raða';

  @override
  String get commonCancel => 'Hætta við';

  @override
  String get commonDownloadFailedRetry =>
      'Niðurhal mistókst. Ýttu tvisvar til að reyna aftur.';

  @override
  String get commonError => 'Villa';

  @override
  String get commonGotIt => 'Í lagi';

  @override
  String get commonLoading => 'Hleður...';

  @override
  String get commonRetry => 'Reyna aftur';

  @override
  String get commonUnknown => 'Óþekkt';

  @override
  String get guidanceNextStep => 'Áfram';

  @override
  String get guidancePreviousStep => 'Til baka';

  @override
  String get guidanceSkip => 'Sleppa';

  @override
  String get helpFaq => 'Algengar spurningar';

  @override
  String get helpFaqNoResults => 'Engar samsvarandi spurningar fundust.';

  @override
  String get helpFaqSearchHint => 'Leita að spurningum...';

  @override
  String get helpTitle => 'Hjálp';

  @override
  String get monetizationPaywallError =>
      'Eitthvað fór úrskeiðis. Reyndu aftur.';

  @override
  String get monetizationPaywallPurchaseButton => 'Opna';

  @override
  String get monetizationPaywallRestoreButton => 'Endurheimta kaup';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Velkomin aftur. Allt er opið á ný.';

  @override
  String get monetizationPaywallStoreRetry => 'Reyna aftur';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Ekki tókst að hlaða inn kaupmöguleikum. Reyndu aftur.';

  @override
  String get monetizationPaywallSubscribeButton => 'Gerast áskrifandi';

  @override
  String get monetizationPaywallSubtitle => 'Ein kaup, þín að eilífu';

  @override
  String get monetizationPaywallTitle => 'Opnaðu allt';

  @override
  String get monetizationRestoreNotFoundToast => 'Engin kaup fundust';

  @override
  String get monetizationRestorePurchasesAction => 'Endurheimta kaup';

  @override
  String get monetizationRestoreSuccessToast => 'Kaup endurheimt';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Ókeypis';

  @override
  String get monetizationStatusLabel => 'Staða';

  @override
  String get monetizationStatusUnlocked => 'Opið';

  @override
  String get monetizationUnlockNudgeBody => 'Opnaðu allt með einum kaupum.';

  @override
  String get monetizationUnlockNudgeCta => 'Opna';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ekki núna';

  @override
  String get monetizationUnlockNudgeTitle => 'Líkaði þér við það?';

  @override
  String get viewerCloseTooltip => 'Loka';

  @override
  String get viewerContentsTooltip => 'Efni';

  @override
  String get viewerNextSectionTooltip => 'Næsti hluti';

  @override
  String get viewerNextUnitTooltip => 'Næsta síða';

  @override
  String get viewerPreviousSectionTooltip => 'Fyrri hluti';

  @override
  String get viewerPreviousUnitTooltip => 'Fyrri síða';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Stillingar';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Síða $current af $total';
  }
}
