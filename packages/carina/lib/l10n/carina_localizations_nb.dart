// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Norwegian Bokmål (`nb`).
class CarinaLocalizationsNb extends CarinaLocalizations {
  CarinaLocalizationsNb([String locale = 'nb']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Legg til likevel';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Åpne \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dette elementet samsvarer med et du allerede har i samlingen din.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dette elementet er allerede i samlingen din.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dette elementet er kanskje allerede i samlingen din.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Allerede i samlingen din';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plattform ikke støttet';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Aktiver lagringstillatelse i innstillingene';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Lagringstillatelse er nødvendig for å legge til elementer';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Noe gikk galt. Vennligst prøv igjen.';

  @override
  String get catalogAddSourceAction => 'Legg til';

  @override
  String get catalogAddSourceHint => 'Adresse';

  @override
  String get catalogAddSourceTitle => 'Legg til katalog';

  @override
  String get catalogAddSourceUnreachable => 'Adressen svarte ikke.';

  @override
  String get catalogAxisAuthor => 'Forfatter';

  @override
  String get catalogAxisLanguage => 'Språk';

  @override
  String get catalogAxisSubject => 'Emne';

  @override
  String get catalogBackToFrontPage => 'Tilbake til forsiden';

  @override
  String get catalogCancelSearch => 'Avbryt søk';

  @override
  String get catalogClearSearch => 'Tøm søk';

  @override
  String get catalogDropKind => 'Fjern typen';

  @override
  String get catalogDropLanguage => 'Fjern språket';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source har $kind, og den har elementer på $language. Men ingenting som er begge deler.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Ingen $kind på $language';
  }

  @override
  String get catalogErrorNetwork => 'Sjekk tilkoblingen og prøv igjen.';

  @override
  String catalogFailBusy(String source) {
    return '$source har det travelt akkurat nå.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source har ikke $what lenger.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ville ikke åpne $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source ber om en innlogging denne appen ikke kan gi ennå.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host svarte med noe denne appen ikke kunne lese.';
  }

  @override
  String get catalogFrontPage => 'forsiden';

  @override
  String get catalogGroupEverythingElse => 'Alt det andre';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementer på denne skjermen, etter $axis',
      one: '$count element på denne skjermen, etter $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Det er ingenting i $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Mer fra denne katalogen';

  @override
  String get catalogMoreInformation => 'Mer informasjon';

  @override
  String get catalogNothingToAcquire =>
      'Ingen nedlastingsformater tilgjengelige';

  @override
  String catalogNothingToShow(String source) {
    return '$source har ikke publisert noe å vise.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source har bare publisert dette i formatet $format, som denne appen ikke kan åpne.';
  }

  @override
  String get catalogOtherFormats => 'Andre formater';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Denne appen snevrer inn elementene på denne skjermen. Resten av katalogen er uendret.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source svarer på dette selv, så hele katalogen snevres inn.';
  }

  @override
  String get catalogPillAnyKind => 'Alt';

  @override
  String get catalogPillAnyLanguage => 'Alle språk';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Type · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Språk · $language';
  }

  @override
  String get catalogRemoveSource => 'Fjern';

  @override
  String catalogResultsFor(String query) {
    return 'Resultater for «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · svarer ikke i dag';
  }

  @override
  String get catalogSearchHint => 'Søk i denne katalogen';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Ingenting i $source samsvarer med «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Søk';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source er allerede på listen din';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n av $total på denne skjermen',
      one: '$n av $total på denne skjermen',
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
      'wayIn': 'elementer på $language fra $source i $wayIn',
      'crumb': '$crumb · bare på $language, ifølge katalogen',
      'search': '$source søkte i sine $kind etter «$query»',
      'other': 'Ett språk, én filtype: det sier katalogen selv.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · katalogens egen rekkefølge';
  }

  @override
  String get catalogSwitcherTitle => 'Kataloger';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source – forside';
  }

  @override
  String get catalogTryAgain => 'Prøv igjen';

  @override
  String catalogVisitWebsite(String source) {
    return 'Besøk $source';
  }

  @override
  String get collectionActionEdit => 'Rediger detaljer';

  @override
  String get collectionFabOpenActions => 'Åpne legg-til-alternativer';

  @override
  String get collectionFilterAll => 'Alle';

  @override
  String get collectionOfflineMode => 'Frakoblet modus';

  @override
  String get collectionSearchHint => 'Søk';

  @override
  String get collectionSortTooltip => 'Sorter';

  @override
  String get commonCancel => 'Avbryt';

  @override
  String get commonDownloadFailedRetry =>
      'Nedlastingen mislyktes. Dobbelttrykk for å prøve igjen.';

  @override
  String get commonError => 'Feil';

  @override
  String get commonGotIt => 'Forstått';

  @override
  String get commonLoading => 'Laster...';

  @override
  String get commonRetry => 'Prøv igjen';

  @override
  String get commonUnknown => 'Ukjent';

  @override
  String get guidanceNextStep => 'Neste';

  @override
  String get guidancePreviousStep => 'Tilbake';

  @override
  String get guidanceSkip => 'Hopp over';

  @override
  String get helpFaq => 'Vanlige spørsmål';

  @override
  String get helpFaqNoResults => 'Ingen matchende spørsmål funnet.';

  @override
  String get helpFaqSearchHint => 'Søk i spørsmål...';

  @override
  String get helpTitle => 'Hjelp';

  @override
  String get monetizationPaywallError => 'Noe gikk galt. Vennligst prøv igjen.';

  @override
  String get monetizationPaywallPurchaseButton => 'Lås opp';

  @override
  String get monetizationPaywallRestoreButton => 'Gjenopprett kjøp';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Velkommen tilbake. Alt er låst opp igjen.';

  @override
  String get monetizationPaywallStoreRetry => 'Prøv igjen';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Kjøpsalternativer kunne ikke lastes inn. Prøv igjen.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonner';

  @override
  String get monetizationPaywallSubtitle => 'Ett kjøp, ditt for alltid';

  @override
  String get monetizationPaywallTitle => 'Lås opp alt';

  @override
  String get monetizationRestoreNotFoundToast => 'Ingen kjøp funnet';

  @override
  String get monetizationRestorePurchasesAction => 'Gjenopprett kjøp';

  @override
  String get monetizationRestoreSuccessToast => 'Kjøp gjenopprettet';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratis';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Låst opp';

  @override
  String get monetizationUnlockNudgeBody => 'Lås opp alt med et engangskjøp.';

  @override
  String get monetizationUnlockNudgeCta => 'Lås opp';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ikke nå';

  @override
  String get monetizationUnlockNudgeTitle => 'Likte du det?';

  @override
  String get viewerCloseTooltip => 'Lukk';

  @override
  String get viewerContentsTooltip => 'Innhold';

  @override
  String get viewerNextSectionTooltip => 'Neste del';

  @override
  String get viewerNextUnitTooltip => 'Neste side';

  @override
  String get viewerPreviousSectionTooltip => 'Forrige del';

  @override
  String get viewerPreviousUnitTooltip => 'Forrige side';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Innstillinger';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Side $current av $total';
  }
}
