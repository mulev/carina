// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Lithuanian (`lt`).
class CarinaLocalizationsLt extends CarinaLocalizations {
  CarinaLocalizationsLt([String locale = 'lt']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Pridėti vis tiek';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Atidaryti „$title“';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Šis elementas atitinka jau jūsų kolekcijoje esantį.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Šis elementas jau yra jūsų kolekcijoje.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Šis elementas galbūt jau yra jūsų kolekcijoje.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Jau yra jūsų kolekcijoje';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nepalaikoma';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Įjunkite saugyklos leidimą nustatymuose';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Saugyklos leidimas reikalingas norint pridėti elementų';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Kažkas nutiko. Prašome bandyti dar kartą.';

  @override
  String get catalogAddSourceAction => 'Pridėti';

  @override
  String get catalogAddSourceHint => 'Adresas';

  @override
  String get catalogAddSourceTitle => 'Pridėti katalogą';

  @override
  String get catalogAddSourceUnreachable => 'Šis adresas neatsakė.';

  @override
  String get catalogAxisAuthor => 'Autorius';

  @override
  String get catalogAxisLanguage => 'Kalba';

  @override
  String get catalogAxisSubject => 'Tema';

  @override
  String get catalogBackToFrontPage => 'Grįžti į pradžios puslapį';

  @override
  String get catalogCancelSearch => 'Atšaukti paiešką';

  @override
  String get catalogClearSearch => 'Išvalyti paiešką';

  @override
  String get catalogDropKind => 'Pašalinti tipą';

  @override
  String get catalogDropLanguage => 'Pašalinti kalbą';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source turi $kind ir elementų $language kalba. Bet nieko, kas būtų ir viena, ir kita.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Nėra $kind $language kalba';
  }

  @override
  String get catalogErrorNetwork => 'Patikrinkite ryšį ir bandykite dar kartą.';

  @override
  String catalogFailBusy(String source) {
    return '$source dabar užimtas.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source nebeturi $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source neatidarė $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source prašo prisijungimo, kurio ši programa dar negali pateikti.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host atsakė kažkuo, ko ši programa negalėjo perskaityti.';
  }

  @override
  String get catalogFrontPage => 'pradžios puslapio';

  @override
  String get catalogGroupEverythingElse => 'Visa kita';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementų šiame ekrane. Grupavimas: $axis',
      few: '$count elementai šiame ekrane. Grupavimas: $axis',
      one: '$count elementas šiame ekrane. Grupavimas: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb nieko nėra.';
  }

  @override
  String get catalogMoreFromSource => 'Daugiau iš šio katalogo';

  @override
  String get catalogMoreInformation => 'Daugiau informacijos';

  @override
  String get catalogNothingToAcquire => 'Nėra galimų atsisiuntimo formatų';

  @override
  String catalogNothingToShow(String source) {
    return '$source nepaskelbė nieko, ką būtų galima parodyti.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source paskelbė tai tik $format formatu, kurio ši programa atverti negali.';
  }

  @override
  String get catalogOtherFormats => 'Kiti formatai';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ši programa susiaurina tik šiame ekrane esančius elementus. Likusi katalogo dalis nesikeičia.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source į tai atsako pats, todėl siaurinamas visas katalogas.';
  }

  @override
  String get catalogPillAnyKind => 'Bet kas';

  @override
  String get catalogPillAnyLanguage => 'Visos kalbos';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Rūšis · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Kalba · $language';
  }

  @override
  String get catalogRemoveSource => 'Pašalinti';

  @override
  String catalogResultsFor(String query) {
    return 'Rezultatai: „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · šiandien neatsako';
  }

  @override
  String get catalogSearchHint => 'Ieškoti šiame kataloge';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Kataloge $source niekas neatitinka užklausos „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Ieškoti';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source jau yra jūsų sąraše';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n iš $total šiame ekrane',
      many: '$n iš $total šiame ekrane',
      few: '$n iš $total šiame ekrane',
      one: '$n iš $total šiame ekrane',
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
      'wayIn': 'elementai $language kalba iš $source skiltyje $wayIn',
      'crumb': '$crumb · tik $language kalba, pagal katalogą',
      'search': '$source ieškojo „$query“ tarp savo $kind',
      'other': 'Viena kalba, vienas failo tipas: taip sako pats katalogas.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · paties katalogo tvarka';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogai';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source pradžios puslapis';
  }

  @override
  String get catalogTryAgain => 'Bandyti dar kartą';

  @override
  String catalogVisitWebsite(String source) {
    return 'Atidaryti $source';
  }

  @override
  String get collectionActionEdit => 'Redaguoti informaciją';

  @override
  String get collectionFabOpenActions => 'Atidaryti pridėjimo parinktis';

  @override
  String get collectionFilterAll => 'Visi';

  @override
  String get collectionOfflineMode => 'Atjungties būsena';

  @override
  String get collectionSearchHint => 'Ieškoti';

  @override
  String get collectionSortTooltip => 'Rikiuoti';

  @override
  String get commonCancel => 'Atšaukti';

  @override
  String get commonDownloadFailedRetry =>
      'Nepavyko atsisiųsti. Bakstelėkite dukart, kad bandytumėte dar kartą.';

  @override
  String get commonError => 'Klaida';

  @override
  String get commonGotIt => 'Supratau';

  @override
  String get commonLoading => 'Kraunama...';

  @override
  String get commonRetry => 'Bandyti dar kartą';

  @override
  String get commonUnknown => 'Nežinoma';

  @override
  String get guidanceNextStep => 'Toliau';

  @override
  String get guidancePreviousStep => 'Atgal';

  @override
  String get guidanceSkip => 'Praleisti';

  @override
  String get helpFaq => 'DUK';

  @override
  String get helpFaqNoResults => 'Nerasta atitinkančių klausimų.';

  @override
  String get helpFaqSearchHint => 'Ieškoti klausimų...';

  @override
  String get helpTitle => 'Pagalba';

  @override
  String get monetizationPaywallError =>
      'Kažkas nutiko. Prašome bandyti dar kartą.';

  @override
  String get monetizationPaywallPurchaseButton => 'Atrakinti';

  @override
  String get monetizationPaywallRestoreButton => 'Atkurti pirkinį';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Sveiki sugrįžę. Viskas vėl atrakinta.';

  @override
  String get monetizationPaywallStoreRetry => 'Bandyti dar kartą';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Nepavyko įkelti pirkimo parinkčių. Bandykite dar kartą.';

  @override
  String get monetizationPaywallSubscribeButton => 'Prenumeruoti';

  @override
  String get monetizationPaywallSubtitle =>
      'Vienas pirkimas – jūsų visam laikui';

  @override
  String get monetizationPaywallTitle => 'Atrakinkite viską';

  @override
  String get monetizationRestoreNotFoundToast => 'Pirkimas nerastas';

  @override
  String get monetizationRestorePurchasesAction => 'Atkurti pirkimus';

  @override
  String get monetizationRestoreSuccessToast => 'Pirkimas atkurtas';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Nemokama';

  @override
  String get monetizationStatusLabel => 'Būsena';

  @override
  String get monetizationStatusUnlocked => 'Atrakinta';

  @override
  String get monetizationUnlockNudgeBody =>
      'Atrakinkite viską vienkartiniu pirkimu.';

  @override
  String get monetizationUnlockNudgeCta => 'Atrakinti';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ne dabar';

  @override
  String get monetizationUnlockNudgeTitle => 'Patiko?';

  @override
  String get viewerCloseTooltip => 'Uždaryti';

  @override
  String get viewerContentsTooltip => 'Turinys';

  @override
  String get viewerNextSectionTooltip => 'Kitas skirsnis';

  @override
  String get viewerNextUnitTooltip => 'Kitas puslapis';

  @override
  String get viewerPreviousSectionTooltip => 'Ankstesnis skirsnis';

  @override
  String get viewerPreviousUnitTooltip => 'Ankstesnis puslapis';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Nustatymai';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$current puslapis iš $total';
  }
}
