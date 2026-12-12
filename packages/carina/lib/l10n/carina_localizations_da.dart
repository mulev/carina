// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Danish (`da`).
class CarinaLocalizationsDa extends CarinaLocalizations {
  CarinaLocalizationsDa([String locale = 'da']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Tilføj alligevel';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Åbn \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dette element matcher et, du allerede har i din samling.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dette element er allerede i din samling.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dette element er muligvis allerede i din samling.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Allerede i din samling';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platform ikke understøttet';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Aktivér lagringstilladelse i indstillinger';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Lagringstilladelse er påkrævet for at tilføje elementer';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Noget gik galt. Prøv venligst igen.';

  @override
  String get catalogAddSourceAction => 'Tilføj';

  @override
  String get catalogAddSourceHint => 'Adresse';

  @override
  String get catalogAddSourceTitle => 'Tilføj katalog';

  @override
  String get catalogAddSourceUnreachable => 'Adressen svarede ikke.';

  @override
  String get catalogAxisAuthor => 'Forfatter';

  @override
  String get catalogAxisLanguage => 'Sprog';

  @override
  String get catalogAxisSubject => 'Emne';

  @override
  String get catalogBackToFrontPage => 'Tilbage til forsiden';

  @override
  String get catalogCancelSearch => 'Annuller søgning';

  @override
  String get catalogClearSearch => 'Ryd søgning';

  @override
  String get catalogDropKind => 'Fjern typen';

  @override
  String get catalogDropLanguage => 'Fjern sproget';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source har $kind, og den har elementer på $language. Men ingen der er begge dele.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Ingen $kind på $language';
  }

  @override
  String get catalogErrorNetwork => 'Tjek din forbindelse og prøv igen.';

  @override
  String catalogFailBusy(String source) {
    return '$source har travlt lige nu.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source har ikke $what længere.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ville ikke åbne $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source beder om et login, som denne app ikke kan give endnu.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host svarede med noget, denne app ikke kunne læse.';
  }

  @override
  String get catalogFrontPage => 'forsiden';

  @override
  String get catalogGroupEverythingElse => 'Alt det andet';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementer på denne skærm, efter $axis',
      one: '$count element på denne skærm, efter $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Der er ikke noget i $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Mere fra dette katalog';

  @override
  String get catalogMoreInformation => 'Flere oplysninger';

  @override
  String get catalogNothingToAcquire => 'Ingen downloadformater tilgængelige';

  @override
  String catalogNothingToShow(String source) {
    return '$source har ikke udgivet noget at vise.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source har kun udgivet dette i formatet $format, som denne app ikke kan åbne.';
  }

  @override
  String get catalogOtherFormats => 'Andre formater';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Denne app indsnævrer elementerne på denne skærm. Resten af kataloget er uændret.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source svarer selv på det, så hele kataloget indsnævres.';
  }

  @override
  String get catalogPillAnyKind => 'Alt';

  @override
  String get catalogPillAnyLanguage => 'Alle sprog';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Type · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Sprog · $language';
  }

  @override
  String get catalogRemoveSource => 'Fjern';

  @override
  String catalogResultsFor(String query) {
    return 'Resultater for “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · svarer ikke i dag';
  }

  @override
  String get catalogSearchHint => 'Søg i dette katalog';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Der er intet i $source, der matcher “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Søg';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source er allerede på din liste';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ud af $total på denne skærm',
      one: '$n ud af $total på denne skærm',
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
      'crumb': '$crumb · kun på $language, ifølge kataloget',
      'search': '$source søgte i sine $kind efter “$query”',
      'other': 'Ét sprog, én filtype: det siger kataloget selv.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · katalogets egen rækkefølge';
  }

  @override
  String get catalogSwitcherTitle => 'Kataloger';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source – forside';
  }

  @override
  String get catalogTryAgain => 'Prøv igen';

  @override
  String catalogVisitWebsite(String source) {
    return 'Besøg $source';
  }

  @override
  String get collectionActionEdit => 'Rediger detaljer';

  @override
  String get collectionFabOpenActions => 'Åbn tilføjelsesindstillinger';

  @override
  String get collectionFilterAll => 'Alle';

  @override
  String get collectionOfflineMode => 'Offlinetilstand';

  @override
  String get collectionSearchHint => 'Søg';

  @override
  String get collectionSortTooltip => 'Sortér';

  @override
  String get commonCancel => 'Annuller';

  @override
  String get commonDownloadFailedRetry =>
      'Download mislykkedes. Tryk to gange for at prøve igen.';

  @override
  String get commonError => 'Fejl';

  @override
  String get commonGotIt => 'Forstået';

  @override
  String get commonLoading => 'Indlæser...';

  @override
  String get commonRetry => 'Prøv igen';

  @override
  String get commonUnknown => 'Ukendt';

  @override
  String get guidanceNextStep => 'Næste';

  @override
  String get guidancePreviousStep => 'Tilbage';

  @override
  String get guidanceSkip => 'Spring over';

  @override
  String get helpFaq => 'Ofte stillede spørgsmål';

  @override
  String get helpFaqNoResults => 'Ingen matchende spørgsmål fundet.';

  @override
  String get helpFaqSearchHint => 'Søg i spørgsmål...';

  @override
  String get helpTitle => 'Hjælp';

  @override
  String get monetizationPaywallError => 'Noget gik galt. Prøv venligst igen.';

  @override
  String get monetizationPaywallPurchaseButton => 'Lås op';

  @override
  String get monetizationPaywallRestoreButton => 'Gendan køb';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Velkommen tilbage. Alt er låst op igen.';

  @override
  String get monetizationPaywallStoreRetry => 'Prøv igen';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Indstillingerne til køb kunne ikke indlæses. Prøv venligst igen.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonner';

  @override
  String get monetizationPaywallSubtitle => 'Ét køb, dit for altid';

  @override
  String get monetizationPaywallTitle => 'Lås alt op';

  @override
  String get monetizationRestoreNotFoundToast => 'Intet køb fundet';

  @override
  String get monetizationRestorePurchasesAction => 'Gendan køb';

  @override
  String get monetizationRestoreSuccessToast => 'Køb gendannet';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratis';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Låst op';

  @override
  String get monetizationUnlockNudgeBody => 'Lås alt op med et engangskøb.';

  @override
  String get monetizationUnlockNudgeCta => 'Lås op';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ikke nu';

  @override
  String get monetizationUnlockNudgeTitle => 'Kunne du lide den?';

  @override
  String get viewerCloseTooltip => 'Luk';

  @override
  String get viewerContentsTooltip => 'Indhold';

  @override
  String get viewerNextSectionTooltip => 'Næste afsnit';

  @override
  String get viewerNextUnitTooltip => 'Næste side';

  @override
  String get viewerPreviousSectionTooltip => 'Forrige afsnit';

  @override
  String get viewerPreviousUnitTooltip => 'Forrige side';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Indstillinger';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Side $current af $total';
  }
}
