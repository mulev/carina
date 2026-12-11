// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Latvian (`lv`).
class CarinaLocalizationsLv extends CarinaLocalizations {
  CarinaLocalizationsLv([String locale = 'lv']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Pievienot tāpat';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Atvērt \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Šis vienums atbilst vienumam, kas jau ir jūsu kolekcijā.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Šis vienums jau ir jūsu kolekcijā.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Šis vienums, iespējams, jau ir jūsu kolekcijā.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Jau ir jūsu kolekcijā';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma netiek atbalstīta';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Lūdzu, iespējojiet krātuves atļauju iestatījumos';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Lai pievienotu vienumus, nepieciešama atļauja piekļuvei krātuvei';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Kaut kas nogāja greizi. Lūdzu, mēģiniet vēlreiz.';

  @override
  String get catalogAddSourceAction => 'Pievienot';

  @override
  String get catalogAddSourceHint => 'Adrese';

  @override
  String get catalogAddSourceTitle => 'Pievienot katalogu';

  @override
  String get catalogAddSourceUnreachable => 'Šī adrese neatbildēja.';

  @override
  String get catalogAxisAuthor => 'Autors';

  @override
  String get catalogAxisLanguage => 'Valoda';

  @override
  String get catalogAxisSubject => 'Tēma';

  @override
  String get catalogBackToFrontPage => 'Atpakaļ uz sākumlapu';

  @override
  String get catalogCancelSearch => 'Atcelt meklēšanu';

  @override
  String get catalogClearSearch => 'Notīrīt meklēšanu';

  @override
  String get catalogDropKind => 'Noņemt veidu';

  @override
  String get catalogDropLanguage => 'Noņemt valodu';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source ir $kind un ir vienumi $language valodā. Bet nav nekā, kas būtu abi vienlaikus.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Nav $kind $language valodā';
  }

  @override
  String get catalogErrorNetwork =>
      'Pārbaudiet savienojumu un mēģiniet vēlreiz.';

  @override
  String catalogFailBusy(String source) {
    return '$source pašlaik ir aizņemts.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source vairs nepiedāvā $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source neatvēra $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source prasa pieteikšanos, ko šī lietotne vēl nevar sniegt.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host atbildēja ar kaut ko, ko šī lietotne nevarēja izlasīt.';
  }

  @override
  String get catalogFrontPage => 'sākumlapu';

  @override
  String get catalogGroupEverythingElse => 'Viss pārējais';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vienumi šajā ekrānā. Grupēšana: $axis',
      one: '$count vienums šajā ekrānā. Grupēšana: $axis',
      zero: '$count vienumu šajā ekrānā. Grupēšana: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb nekā nav.';
  }

  @override
  String get catalogMoreFromSource => 'Vairāk no šī kataloga';

  @override
  String get catalogMoreInformation => 'Vairāk informācijas';

  @override
  String get catalogNothingToAcquire => 'Nav pieejamu lejupielādes formātu';

  @override
  String catalogNothingToShow(String source) {
    return '$source nav publicējis neko, ko rādīt.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source to publicējis tikai $format formātā, ko šī lietotne nevar atvērt.';
  }

  @override
  String get catalogOtherFormats => 'Citi formāti';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Šī lietotne sašaurina tikai šajā ekrānā redzamos vienumus. Pārējais katalogs paliek nemainīgs.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source uz to atbild pats, tāpēc tiek sašaurināts viss katalogs.';
  }

  @override
  String get catalogPillAnyKind => 'Jebkas';

  @override
  String get catalogPillAnyLanguage => 'Jebkura valoda';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Veids · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Valoda · $language';
  }

  @override
  String get catalogRemoveSource => 'Noņemt';

  @override
  String catalogResultsFor(String query) {
    return 'Rezultāti: “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · šodien neatbild';
  }

  @override
  String get catalogSearchHint => 'Meklēt šajā katalogā';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Katalogā $source nekas neatbilst “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Meklēt';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source jau ir jūsu sarakstā';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n no $total šajā ekrānā',
      one: '$n no $total šajā ekrānā',
      zero: '$n no $total šajā ekrānā',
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
      'wayIn': 'vienumi $language valodā no $source sadaļā $wayIn',
      'crumb': '$crumb · tikai $language valodā, pēc kataloga',
      'search': '$source meklēja “$query” savos $kind',
      'other': 'Viena valoda, viens faila tips: tā saka pats katalogs.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · paša kataloga secība';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogi';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source sākumlapa';
  }

  @override
  String get catalogTryAgain => 'Mēģināt vēlreiz';

  @override
  String catalogVisitWebsite(String source) {
    return 'Apmeklēt $source';
  }

  @override
  String get collectionActionEdit => 'Rediģēt detaļas';

  @override
  String get collectionFabOpenActions => 'Atvērt pievienošanas opcijas';

  @override
  String get collectionFilterAll => 'Visi';

  @override
  String get collectionOfflineMode => 'Bezsaistes režīms';

  @override
  String get collectionSearchHint => 'Meklēt';

  @override
  String get collectionSortTooltip => 'Kārtot';

  @override
  String get commonCancel => 'Atcelt';

  @override
  String get commonDownloadFailedRetry =>
      'Lejupielāde neizdevās. Divreiz pieskarieties, lai mēģinātu vēlreiz.';

  @override
  String get commonError => 'Kļūda';

  @override
  String get commonGotIt => 'Sapratu';

  @override
  String get commonLoading => 'Ielādē...';

  @override
  String get commonRetry => 'Mēģināt vēlreiz';

  @override
  String get commonUnknown => 'Nezināms';

  @override
  String get guidanceNextStep => 'Tālāk';

  @override
  String get guidancePreviousStep => 'Atpakaļ';

  @override
  String get guidanceSkip => 'Izlaist';

  @override
  String get helpFaq => 'Biežie jautājumi';

  @override
  String get helpFaqNoResults => 'Nav atrasts neviens atbilstošs jautājums.';

  @override
  String get helpFaqSearchHint => 'Meklēt jautājumus...';

  @override
  String get helpTitle => 'Palīdzība';

  @override
  String get monetizationPaywallError =>
      'Kaut kas nogāja greizi. Lūdzu, mēģiniet vēlreiz.';

  @override
  String get monetizationPaywallPurchaseButton => 'Atbloķēt';

  @override
  String get monetizationPaywallRestoreButton => 'Atjaunot pirkumu';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Laipni lūdzam atpakaļ. Viss atkal ir atbloķēts.';

  @override
  String get monetizationPaywallStoreRetry => 'Mēģināt vēlreiz';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Nevarēja ielādēt pirkuma opcijas. Lūdzu, mēģiniet vēlreiz.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonēt';

  @override
  String get monetizationPaywallSubtitle =>
      'Viens pirkums — jūsu uz visiem laikiem';

  @override
  String get monetizationPaywallTitle => 'Atbloķējiet visu';

  @override
  String get monetizationRestoreNotFoundToast => 'Pirkums nav atrasts';

  @override
  String get monetizationRestorePurchasesAction => 'Atjaunot pirkumus';

  @override
  String get monetizationRestoreSuccessToast => 'Pirkums atjaunots';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Bezmaksas';

  @override
  String get monetizationStatusLabel => 'Statuss';

  @override
  String get monetizationStatusUnlocked => 'Atbloķēts';

  @override
  String get monetizationUnlockNudgeBody =>
      'Atbloķējiet visu ar vienreizēju pirkumu.';

  @override
  String get monetizationUnlockNudgeCta => 'Atbloķēt';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ne tagad';

  @override
  String get monetizationUnlockNudgeTitle => 'Patika?';

  @override
  String get viewerCloseTooltip => 'Aizvērt';

  @override
  String get viewerContentsTooltip => 'Saturs';

  @override
  String get viewerNextSectionTooltip => 'Nākamā sadaļa';

  @override
  String get viewerNextUnitTooltip => 'Nākamā lapa';

  @override
  String get viewerPreviousSectionTooltip => 'Iepriekšējā sadaļa';

  @override
  String get viewerPreviousUnitTooltip => 'Iepriekšējā lapa';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Iestatījumi';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$current. lappuse no $total';
  }
}
