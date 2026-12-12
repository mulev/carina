// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovenian (`sl`).
class CarinaLocalizationsSl extends CarinaLocalizations {
  CarinaLocalizationsSl([String locale = 'sl']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Dodaj vseeno';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Odpri \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ta element ustreza enemu, ki je že v vaši zbirki.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ta element je že v vaši zbirki.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ta element je morda že v vaši zbirki.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Že v vaši zbirki';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma ni podprta';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Omogočite dovoljenje za shrambo v nastavitvah';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Za dodajanje elementov je potrebno dovoljenje za shrambo';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Nekaj je šlo narobe. Prosimo poskusite znova.';

  @override
  String get catalogAddSourceAction => 'Dodaj';

  @override
  String get catalogAddSourceHint => 'Naslov';

  @override
  String get catalogAddSourceTitle => 'Dodaj katalog';

  @override
  String get catalogAddSourceUnreachable => 'Ta naslov se ni odzval.';

  @override
  String get catalogAxisAuthor => 'Avtor';

  @override
  String get catalogAxisLanguage => 'Jezik';

  @override
  String get catalogAxisSubject => 'Tema';

  @override
  String get catalogBackToFrontPage => 'Nazaj na začetno stran';

  @override
  String get catalogCancelSearch => 'Prekliči iskanje';

  @override
  String get catalogClearSearch => 'Počisti iskanje';

  @override
  String get catalogDropKind => 'Odstrani vrsto';

  @override
  String get catalogDropLanguage => 'Odstrani jezik';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source ima $kind in elementi v jeziku $language. Nič pa ni oboje hkrati.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Ni $kind v jeziku $language';
  }

  @override
  String get catalogErrorNetwork => 'Preverite povezavo in poskusite znova.';

  @override
  String catalogFailBusy(String source) {
    return '$source je trenutno zaseden.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source nima več $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ni odprl $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source zahteva prijavo, ki je ta aplikacija še ne zmore.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host je odgovoril z nečim, česar ta aplikacija ni mogla prebrati.';
  }

  @override
  String get catalogFrontPage => 'začetne strani';

  @override
  String get catalogGroupEverythingElse => 'Vse drugo';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementov na tem zaslonu. Združevanje: $axis',
      few: '$count elementi na tem zaslonu. Združevanje: $axis',
      two: '$count elementa na tem zaslonu. Združevanje: $axis',
      one: '$count element na tem zaslonu. Združevanje: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'V $crumb ni ničesar.';
  }

  @override
  String get catalogMoreFromSource => 'Več iz tega kataloga';

  @override
  String get catalogMoreInformation => 'Več informacij';

  @override
  String get catalogNothingToAcquire => 'Ni razpoložljivih formatov za prenos';

  @override
  String catalogNothingToShow(String source) {
    return '$source ni objavil ničesar za prikaz.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source je to objavil samo v zapisu $format, ki ga ta aplikacija ne zna odpreti.';
  }

  @override
  String get catalogOtherFormats => 'Drugi formati';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ta aplikacija zoži elemente samo na tem zaslonu. Preostanek kataloga ostane nespremenjen.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source na to odgovori sam, zato se zoži celoten katalog.';
  }

  @override
  String get catalogPillAnyKind => 'Karkoli';

  @override
  String get catalogPillAnyLanguage => 'Vsi jeziki';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Vrsta · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Jezik · $language';
  }

  @override
  String get catalogRemoveSource => 'Odstrani';

  @override
  String catalogResultsFor(String query) {
    return 'Rezultati za »$query«';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · danes se ne odziva';
  }

  @override
  String get catalogSearchHint => 'Iskanje po tem katalogu';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'V katalogu $source ni ničesar, kar bi ustrezalo »$query«.';
  }

  @override
  String get catalogSearchTooltip => 'Iskanje';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source je že na vašem seznamu';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n od $total na tem zaslonu',
      few: '$n od $total na tem zaslonu',
      two: '$n od $total na tem zaslonu',
      one: '$n od $total na tem zaslonu',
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
      'wayIn': 'elementi v jeziku $language iz $source v $wayIn',
      'crumb': '$crumb · samo v jeziku $language, po katalogu',
      'search': '$source je med svojimi $kind iskal »$query«',
      'other': 'En jezik, ena vrsta datoteke: tako pravi sam katalog.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · vrstni red samega kataloga';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogi';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Začetna stran – $source';
  }

  @override
  String get catalogTryAgain => 'Poskusi znova';

  @override
  String catalogVisitWebsite(String source) {
    return 'Obišči $source';
  }

  @override
  String get collectionActionEdit => 'Uredi podrobnosti';

  @override
  String get collectionFabOpenActions => 'Odpri možnosti dodajanja';

  @override
  String get collectionFilterAll => 'Vse';

  @override
  String get collectionOfflineMode => 'Brez povezave';

  @override
  String get collectionSearchHint => 'Iskanje';

  @override
  String get collectionSortTooltip => 'Razvrsti';

  @override
  String get commonCancel => 'Prekliči';

  @override
  String get commonDownloadFailedRetry =>
      'Prenos ni uspel. Dvakrat tapnite za vnovičen poskus.';

  @override
  String get commonError => 'Napaka';

  @override
  String get commonGotIt => 'Razumem';

  @override
  String get commonLoading => 'Nalaganje...';

  @override
  String get commonRetry => 'Poskusi znova';

  @override
  String get commonUnknown => 'Neznano';

  @override
  String get guidanceNextStep => 'Naprej';

  @override
  String get guidancePreviousStep => 'Nazaj';

  @override
  String get guidanceSkip => 'Preskoči';

  @override
  String get helpFaq => 'Pogosta vprašanja';

  @override
  String get helpFaqNoResults => 'Ustreznih vprašanj ni bilo mogoče najti.';

  @override
  String get helpFaqSearchHint => 'Iskanje vprašanj...';

  @override
  String get helpTitle => 'Pomoč';

  @override
  String get monetizationPaywallError =>
      'Nekaj je šlo narobe. Prosimo poskusite znova.';

  @override
  String get monetizationPaywallPurchaseButton => 'Odkleni';

  @override
  String get monetizationPaywallRestoreButton => 'Obnovi nakup';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Dobrodošli nazaj. Vse je spet odklenjeno.';

  @override
  String get monetizationPaywallStoreRetry => 'Poskusi znova';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Možnosti nakupa ni mogoče naložiti. Prosimo, poskusite znova.';

  @override
  String get monetizationPaywallSubscribeButton => 'Naroči se';

  @override
  String get monetizationPaywallSubtitle => 'En nakup, za vedno vaš';

  @override
  String get monetizationPaywallTitle => 'Odklenite vse';

  @override
  String get monetizationRestoreNotFoundToast => 'Nakup ni bil najden';

  @override
  String get monetizationRestorePurchasesAction => 'Obnovi nakupe';

  @override
  String get monetizationRestoreSuccessToast => 'Nakup obnovljen';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Brezplačno';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Odklenjeno';

  @override
  String get monetizationUnlockNudgeBody =>
      'Odklenite vse z enkratnim nakupom.';

  @override
  String get monetizationUnlockNudgeCta => 'Odkleni';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ne zdaj';

  @override
  String get monetizationUnlockNudgeTitle => 'Ste uživali?';

  @override
  String get viewerCloseTooltip => 'Zapri';

  @override
  String get viewerContentsTooltip => 'Kazalo';

  @override
  String get viewerNextSectionTooltip => 'Naslednji razdelek';

  @override
  String get viewerNextUnitTooltip => 'Naslednja stran';

  @override
  String get viewerPreviousSectionTooltip => 'Prejšnji razdelek';

  @override
  String get viewerPreviousUnitTooltip => 'Prejšnja stran';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Nastavitve';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Stran $current od $total';
  }
}
