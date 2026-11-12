// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Croatian (`hr`).
class CarinaLocalizationsHr extends CarinaLocalizations {
  CarinaLocalizationsHr([String locale = 'hr']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Dodaj svejedno';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Otvori \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ova stavka odgovara jednoj koja već postoji u vašoj zbirci.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ova stavka već je u vašoj zbirci.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ova stavka možda je već u vašoj zbirci.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Već u vašoj zbirci';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nije podržana';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Omogućite dozvolu za pohranu u postavkama';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Dozvola za pohranu je potrebna za dodavanje stavki';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Nešto je pošlo po krivu. Molimo pokušajte ponovno.';

  @override
  String get catalogAddSourceAction => 'Dodaj';

  @override
  String get catalogAddSourceHint => 'Adresa';

  @override
  String get catalogAddSourceTitle => 'Dodaj katalog';

  @override
  String get catalogAddSourceUnreachable => 'Ta adresa nije odgovorila.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Jezik';

  @override
  String get catalogAxisSubject => 'Tema';

  @override
  String get catalogBackToFrontPage => 'Natrag na početnu stranicu';

  @override
  String get catalogCancelSearch => 'Otkaži pretragu';

  @override
  String get catalogClearSearch => 'Očisti pretragu';

  @override
  String get catalogDropKind => 'Ukloni vrstu';

  @override
  String get catalogDropLanguage => 'Ukloni jezik';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source ima $kind, ima i stavke na jeziku $language. Ali ništa što je oboje.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Nema $kind na jeziku $language';
  }

  @override
  String get catalogErrorNetwork => 'Provjerite vezu i pokušajte ponovno.';

  @override
  String catalogFailBusy(String source) {
    return '$source je trenutačno zauzet.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source više ne nudi $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source nije otvorio $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source traži prijavu koju ova aplikacija još ne može dati.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host je odgovorio nečim što ova aplikacija nije mogla pročitati.';
  }

  @override
  String get catalogFrontPage => 'početnu stranicu';

  @override
  String get catalogGroupEverythingElse => 'Sve ostalo';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stavki na ovom zaslonu. Grupiranje: $axis',
      few: '$count stavke na ovom zaslonu. Grupiranje: $axis',
      one: '$count stavka na ovom zaslonu. Grupiranje: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'U $crumb nema ničega.';
  }

  @override
  String get catalogMoreFromSource => 'Još iz ovog kataloga';

  @override
  String get catalogMoreInformation => 'Više informacija';

  @override
  String get catalogNothingToAcquire => 'Nema dostupnih formata za preuzimanje';

  @override
  String catalogNothingToShow(String source) {
    return '$source nije objavio ništa za prikaz.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source je ovo objavio samo u formatu $format, a tu vrstu datoteke ova aplikacija ne može otvoriti.';
  }

  @override
  String get catalogOtherFormats => 'Ostali formati';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ova aplikacija sužava stavke samo na ovom zaslonu. Ostatak kataloga ostaje isti.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source na to odgovara sam, pa se sužava cijeli katalog.';
  }

  @override
  String get catalogPillAnyKind => 'Sve';

  @override
  String get catalogPillAnyLanguage => 'Svi jezici';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Vrsta · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Jezik · $language';
  }

  @override
  String get catalogRemoveSource => 'Ukloni';

  @override
  String catalogResultsFor(String query) {
    return 'Rezultati za „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · danas ne odgovara';
  }

  @override
  String get catalogSearchHint => 'Pretraži ovaj katalog';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'U katalogu $source ništa ne odgovara upitu „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Pretraži';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source već je na vašem popisu';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n od $total na ovom zaslonu',
      few: '$n od $total na ovom zaslonu',
      one: '$n od $total na ovom zaslonu',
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
      'wayIn': 'stavke na $language iz $source u $wayIn',
      'crumb': '$crumb · samo na $language, prema katalogu',
      'search': '$source je pretražio svoje $kind za „$query“',
      'other': 'Jedan jezik, jedna vrsta datoteke: tako kaže sam katalog.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · vlastiti redoslijed kataloga';
  }

  @override
  String get catalogSwitcherTitle => 'Katalozi';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source – početna stranica';
  }

  @override
  String get catalogTryAgain => 'Pokušaj ponovno';

  @override
  String catalogVisitWebsite(String source) {
    return 'Posjeti $source';
  }

  @override
  String get collectionActionEdit => 'Uredi detalje';

  @override
  String get collectionFabOpenActions => 'Otvori mogućnosti dodavanja';

  @override
  String get collectionFilterAll => 'Sve';

  @override
  String get collectionOfflineMode => 'Izvanmrežni način';

  @override
  String get collectionSearchHint => 'Pretraži';

  @override
  String get collectionSortTooltip => 'Sortiraj';

  @override
  String get commonCancel => 'Odustani';

  @override
  String get commonDownloadFailedRetry =>
      'Preuzimanje nije uspjelo. Dvaput dodirnite za ponovni pokušaj.';

  @override
  String get commonError => 'Pogreška';

  @override
  String get commonGotIt => 'U redu';

  @override
  String get commonLoading => 'Učitavanje...';

  @override
  String get commonRetry => 'Pokušaj ponovo';

  @override
  String get commonUnknown => 'Nepoznato';

  @override
  String get guidanceNextStep => 'Dalje';

  @override
  String get guidancePreviousStep => 'Natrag';

  @override
  String get guidanceSkip => 'Preskoči';

  @override
  String get helpFaq => 'Česta pitanja';

  @override
  String get helpFaqNoResults => 'Nisu pronađena odgovarajuća pitanja.';

  @override
  String get helpFaqSearchHint => 'Pretraži pitanja...';

  @override
  String get helpTitle => 'Pomoć';

  @override
  String get monetizationPaywallError =>
      'Nešto je pošlo po krivu. Molimo pokušajte ponovno.';

  @override
  String get monetizationPaywallPurchaseButton => 'Otključaj';

  @override
  String get monetizationPaywallRestoreButton => 'Vrati kupnju';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Dobrodošli natrag. Sve je ponovno otključano.';

  @override
  String get monetizationPaywallStoreRetry => 'Pokušaj ponovno';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Nije moguće učitati opcije kupnje. Molimo pokušajte ponovo.';

  @override
  String get monetizationPaywallSubscribeButton => 'Pretplati se';

  @override
  String get monetizationPaywallSubtitle => 'Jedna kupnja, zauvijek vaša';

  @override
  String get monetizationPaywallTitle => 'Otključajte sve';

  @override
  String get monetizationRestoreNotFoundToast => 'Kupnja nije pronađena';

  @override
  String get monetizationRestorePurchasesAction => 'Obnovi kupnje';

  @override
  String get monetizationRestoreSuccessToast => 'Kupnja obnovljena';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Besplatno';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Otključano';

  @override
  String get monetizationUnlockNudgeBody =>
      'Otključajte sve jednokratnom kupnjom.';

  @override
  String get monetizationUnlockNudgeCta => 'Otključaj';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ne sada';

  @override
  String get monetizationUnlockNudgeTitle => 'Svidjelo vam se?';

  @override
  String get viewerCloseTooltip => 'Zatvori';

  @override
  String get viewerContentsTooltip => 'Sadržaj';

  @override
  String get viewerNextSectionTooltip => 'Sljedeći odjeljak';

  @override
  String get viewerNextUnitTooltip => 'Sljedeća stranica';

  @override
  String get viewerPreviousSectionTooltip => 'Prethodni odjeljak';

  @override
  String get viewerPreviousUnitTooltip => 'Prethodna stranica';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Postavke';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Stranica $current od $total';
  }
}
