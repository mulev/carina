// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class CarinaLocalizationsNl extends CarinaLocalizations {
  CarinaLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Toch toevoegen';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Open \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dit item komt overeen met een item dat al in je collectie staat.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dit item staat al in je collectie.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dit item staat misschien al in je collectie.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Al in je collectie';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platform niet ondersteund';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Schakel opslagmachtiging in via instellingen';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Opslagmachtiging is vereist om items toe te voegen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Er is iets misgegaan. Probeer het opnieuw.';

  @override
  String get catalogAddSourceAction => 'Toevoegen';

  @override
  String get catalogAddSourceHint => 'Adres';

  @override
  String get catalogAddSourceTitle => 'Catalogus toevoegen';

  @override
  String get catalogAddSourceUnreachable => 'Dat adres gaf geen antwoord.';

  @override
  String get catalogAxisAuthor => 'Auteur';

  @override
  String get catalogAxisLanguage => 'Taal';

  @override
  String get catalogAxisSubject => 'Onderwerp';

  @override
  String get catalogBackToFrontPage => 'Terug naar de startpagina';

  @override
  String get catalogCancelSearch => 'Zoeken annuleren';

  @override
  String get catalogClearSearch => 'Zoekbalk wissen';

  @override
  String get catalogDropKind => 'Soort wissen';

  @override
  String get catalogDropLanguage => 'Taal wissen';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source heeft $kind en items in het $language. Maar niets dat allebei is.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Geen $kind in het $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Controleer je verbinding en probeer het opnieuw.';

  @override
  String catalogFailBusy(String source) {
    return '$source heeft het nu druk.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source heeft $what niet meer.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source wilde $what niet openen.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source vraagt om een aanmelding die deze app nog niet kan geven.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host antwoordde met iets dat deze app niet kon lezen.';
  }

  @override
  String get catalogFrontPage => 'de startpagina';

  @override
  String get catalogGroupEverythingElse => 'Al het andere';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items op dit scherm, op $axis',
      one: '$count item op dit scherm, op $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Er staat niets in $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Meer uit deze catalogus';

  @override
  String get catalogMoreInformation => 'Meer informatie';

  @override
  String get catalogNothingToAcquire => 'Geen downloadformaten beschikbaar';

  @override
  String catalogNothingToShow(String source) {
    return '$source heeft niets gepubliceerd om te tonen.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source publiceert dit alleen als $format, en dat bestandstype kan deze app niet openen.';
  }

  @override
  String get catalogOtherFormats => 'Andere formaten';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Deze app beperkt de items op dit scherm. De rest van de catalogus blijft ongewijzigd.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source beantwoordt dit zelf, dus de hele catalogus wordt beperkt.';
  }

  @override
  String get catalogPillAnyKind => 'Alles';

  @override
  String get catalogPillAnyLanguage => 'Alle talen';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Soort · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Taal · $language';
  }

  @override
  String get catalogRemoveSource => 'Verwijderen';

  @override
  String catalogResultsFor(String query) {
    return 'Resultaten voor “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · reageert vandaag niet';
  }

  @override
  String get catalogSearchHint => 'Zoek in deze catalogus';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Niets in $source komt overeen met “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Zoeken';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source staat al in je lijst';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n van de $total op dit scherm',
      one: '$n van de $total op dit scherm',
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
      'wayIn': 'items in het $language van $source in $wayIn',
      'crumb': '$crumb · alleen in het $language, volgens de catalogus',
      'search': '$source zocht in zijn $kind naar “$query”',
      'other': 'Eén taal, één bestandstype: dat zegt de catalogus zelf.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · de volgorde van de catalogus zelf';
  }

  @override
  String get catalogSwitcherTitle => 'Catalogi';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Startpagina van $source';
  }

  @override
  String get catalogTryAgain => 'Opnieuw proberen';

  @override
  String catalogVisitWebsite(String source) {
    return 'Ga naar $source';
  }

  @override
  String get collectionActionEdit => 'Details bewerken';

  @override
  String get collectionFabOpenActions => 'Toevoegopties openen';

  @override
  String get collectionFilterAll => 'Alles';

  @override
  String get collectionOfflineMode => 'Offlinemodus';

  @override
  String get collectionSearchHint => 'Zoeken';

  @override
  String get collectionSortTooltip => 'Sorteren';

  @override
  String get commonCancel => 'Annuleren';

  @override
  String get commonDownloadFailedRetry =>
      'Downloaden mislukt. Dubbeltik om het opnieuw te proberen.';

  @override
  String get commonError => 'Fout';

  @override
  String get commonGotIt => 'Begrepen';

  @override
  String get commonLoading => 'Laden...';

  @override
  String get commonRetry => 'Opnieuw proberen';

  @override
  String get commonUnknown => 'Onbekend';

  @override
  String get guidanceNextStep => 'Volgende';

  @override
  String get guidancePreviousStep => 'Terug';

  @override
  String get guidanceSkip => 'Overslaan';

  @override
  String get helpFaq => 'Veelgestelde vragen';

  @override
  String get helpFaqNoResults => 'Geen overeenkomende vragen gevonden.';

  @override
  String get helpFaqSearchHint => 'Zoek vragen...';

  @override
  String get helpTitle => 'Help';

  @override
  String get monetizationPaywallError =>
      'Er is iets misgegaan. Probeer het opnieuw.';

  @override
  String get monetizationPaywallPurchaseButton => 'Ontgrendelen';

  @override
  String get monetizationPaywallRestoreButton => 'Aankoop herstellen';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Welkom terug. Alles is weer ontgrendeld.';

  @override
  String get monetizationPaywallStoreRetry => 'Opnieuw proberen';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Aankoopopties konden niet worden geladen. Probeer het opnieuw.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonneren';

  @override
  String get monetizationPaywallSubtitle => 'Eén aankoop, voor altijd van jou';

  @override
  String get monetizationPaywallTitle => 'Alles ontgrendelen';

  @override
  String get monetizationRestoreNotFoundToast => 'Geen aankoop gevonden';

  @override
  String get monetizationRestorePurchasesAction => 'Aankopen herstellen';

  @override
  String get monetizationRestoreSuccessToast => 'Aankoop hersteld';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratis';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Ontgrendeld';

  @override
  String get monetizationUnlockNudgeBody =>
      'Ontgrendel alles met een eenmalige aankoop.';

  @override
  String get monetizationUnlockNudgeCta => 'Ontgrendelen';

  @override
  String get monetizationUnlockNudgeDismiss => 'Niet nu';

  @override
  String get monetizationUnlockNudgeTitle => 'Beviel het je?';

  @override
  String get viewerCloseTooltip => 'Sluiten';

  @override
  String get viewerContentsTooltip => 'Inhoud';

  @override
  String get viewerNextSectionTooltip => 'Volgende sectie';

  @override
  String get viewerNextUnitTooltip => 'Volgende pagina';

  @override
  String get viewerPreviousSectionTooltip => 'Vorige sectie';

  @override
  String get viewerPreviousUnitTooltip => 'Vorige pagina';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Instellingen';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Pagina $current van $total';
  }
}
