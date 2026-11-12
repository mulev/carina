// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swedish (`sv`).
class CarinaLocalizationsSv extends CarinaLocalizations {
  CarinaLocalizationsSv([String locale = 'sv']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Lägg till ändå';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Öppna \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Det här objektet matchar ett som redan finns i din samling.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Det här objektet finns redan i din samling.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Det här objektet kanske redan finns i din samling.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Redan i din samling';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plattformen stöds inte';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Aktivera lagringsbehörighet i inställningarna';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Lagringsbehörighet krävs för att lägga till objekt';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Något gick fel. Vänligen försök igen.';

  @override
  String get catalogAddSourceAction => 'Lägg till';

  @override
  String get catalogAddSourceHint => 'Adress';

  @override
  String get catalogAddSourceTitle => 'Lägg till katalog';

  @override
  String get catalogAddSourceUnreachable => 'Adressen svarade inte.';

  @override
  String get catalogAxisAuthor => 'Författare';

  @override
  String get catalogAxisLanguage => 'Språk';

  @override
  String get catalogAxisSubject => 'Ämne';

  @override
  String get catalogBackToFrontPage => 'Tillbaka till startsidan';

  @override
  String get catalogCancelSearch => 'Avbryt sökning';

  @override
  String get catalogClearSearch => 'Rensa sökning';

  @override
  String get catalogDropKind => 'Ta bort typen';

  @override
  String get catalogDropLanguage => 'Ta bort språket';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source har $kind och objekt på $language. Men inget som är både och.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Inga $kind på $language';
  }

  @override
  String get catalogErrorNetwork => 'Kontrollera anslutningen och försök igen.';

  @override
  String catalogFailBusy(String source) {
    return '$source har mycket att göra just nu.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source har inte $what längre.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source öppnade inte $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source vill ha en inloggning som den här appen inte kan ge än.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host svarade med något som den här appen inte kunde läsa.';
  }

  @override
  String get catalogFrontPage => 'startsidan';

  @override
  String get catalogGroupEverythingElse => 'Allt annat';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objekt på den här skärmen, efter $axis',
      one: '$count objekt på den här skärmen, efter $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Det finns inget i $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Mer från den här katalogen';

  @override
  String get catalogMoreInformation => 'Mer information';

  @override
  String get catalogNothingToAcquire => 'Inga nedladdningsformat tillgängliga';

  @override
  String catalogNothingToShow(String source) {
    return '$source har inte publicerat något att visa.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source har bara publicerat det här i formatet $format, som den här appen inte kan öppna.';
  }

  @override
  String get catalogOtherFormats => 'Andra format';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Den här appen avgränsar objekten på den här skärmen. Resten av katalogen är oförändrad.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source svarar på det själv, så hela katalogen avgränsas.';
  }

  @override
  String get catalogPillAnyKind => 'Allt';

  @override
  String get catalogPillAnyLanguage => 'Alla språk';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Typ · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Språk · $language';
  }

  @override
  String get catalogRemoveSource => 'Ta bort';

  @override
  String catalogResultsFor(String query) {
    return 'Resultat för ”$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · svarar inte idag';
  }

  @override
  String get catalogSearchHint => 'Sök i den här katalogen';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Inget i $source matchar ”$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Sök';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source finns redan i din lista';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n av $total på den här skärmen',
      one: '$n av $total på den här skärmen',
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
      'wayIn': 'objekt på $language från $source i $wayIn',
      'crumb': '$crumb · endast på $language, enligt katalogen',
      'search': '$source sökte i sina $kind efter ”$query”',
      'other': 'Ett språk, en filtyp: det säger katalogen själv.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · katalogens egen ordning';
  }

  @override
  String get catalogSwitcherTitle => 'Kataloger';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source – startsida';
  }

  @override
  String get catalogTryAgain => 'Försök igen';

  @override
  String catalogVisitWebsite(String source) {
    return 'Besök $source';
  }

  @override
  String get collectionActionEdit => 'Redigera detaljer';

  @override
  String get collectionFabOpenActions => 'Öppna lägg till-alternativ';

  @override
  String get collectionFilterAll => 'Alla';

  @override
  String get collectionOfflineMode => 'Offlineläge';

  @override
  String get collectionSearchHint => 'Sök';

  @override
  String get collectionSortTooltip => 'Sortera';

  @override
  String get commonCancel => 'Avbryt';

  @override
  String get commonDownloadFailedRetry =>
      'Nedladdningen misslyckades. Tryck två gånger för att försöka igen.';

  @override
  String get commonError => 'Fel';

  @override
  String get commonGotIt => 'Uppfattat';

  @override
  String get commonLoading => 'Laddar...';

  @override
  String get commonRetry => 'Försök igen';

  @override
  String get commonUnknown => 'Okänd';

  @override
  String get guidanceNextStep => 'Nästa';

  @override
  String get guidancePreviousStep => 'Tillbaka';

  @override
  String get guidanceSkip => 'Hoppa över';

  @override
  String get helpFaq => 'Vanliga frågor';

  @override
  String get helpFaqNoResults => 'Inga matchande frågor hittades.';

  @override
  String get helpFaqSearchHint => 'Sök frågor...';

  @override
  String get helpTitle => 'Hjälp';

  @override
  String get monetizationPaywallError =>
      'Något gick fel. Vänligen försök igen.';

  @override
  String get monetizationPaywallPurchaseButton => 'Lås upp';

  @override
  String get monetizationPaywallRestoreButton => 'Återställ köp';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Välkommen tillbaka. Allt är upplåst igen.';

  @override
  String get monetizationPaywallStoreRetry => 'Försök igen';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Det gick inte att läsa in köpalternativ. Försök igen.';

  @override
  String get monetizationPaywallSubscribeButton => 'Prenumerera';

  @override
  String get monetizationPaywallSubtitle => 'Ett köp, ditt för alltid';

  @override
  String get monetizationPaywallTitle => 'Lås upp allt';

  @override
  String get monetizationRestoreNotFoundToast => 'Inget köp hittades';

  @override
  String get monetizationRestorePurchasesAction => 'Återställ köp';

  @override
  String get monetizationRestoreSuccessToast => 'Köp återställt';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratis';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Upplåst';

  @override
  String get monetizationUnlockNudgeBody => 'Lås upp allt med ett engångsköp.';

  @override
  String get monetizationUnlockNudgeCta => 'Lås upp';

  @override
  String get monetizationUnlockNudgeDismiss => 'Inte nu';

  @override
  String get monetizationUnlockNudgeTitle => 'Njöt du av det?';

  @override
  String get viewerCloseTooltip => 'Stäng';

  @override
  String get viewerContentsTooltip => 'Innehåll';

  @override
  String get viewerNextSectionTooltip => 'Nästa avsnitt';

  @override
  String get viewerNextUnitTooltip => 'Nästa sida';

  @override
  String get viewerPreviousSectionTooltip => 'Föregående avsnitt';

  @override
  String get viewerPreviousUnitTooltip => 'Föregående sida';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Inställningar';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Sida $current av $total';
  }
}
