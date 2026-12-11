// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Finnish (`fi`).
class CarinaLocalizationsFi extends CarinaLocalizations {
  CarinaLocalizationsFi([String locale = 'fi']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Lisää silti';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Avaa \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Tämä kohde vastaa yhtä, joka on jo kokoelmassasi.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Tämä kohde on jo kokoelmassasi.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Tämä kohde saattaa olla jo kokoelmassasi.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Jo kokoelmassasi';

  @override
  String get acquisitionPermissionPlatformNotSupported => 'Alustaa ei tueta';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Ota tallennustilan käyttöoikeus käyttöön asetuksissa';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Tallennustilan käyttöoikeus vaaditaan kohteiden lisäämiseen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Jotain meni pieleen. Yritä uudelleen.';

  @override
  String get catalogAddSourceAction => 'Lisää';

  @override
  String get catalogAddSourceHint => 'Osoite';

  @override
  String get catalogAddSourceTitle => 'Lisää luettelo';

  @override
  String get catalogAddSourceUnreachable => 'Osoite ei vastannut.';

  @override
  String get catalogAxisAuthor => 'Tekijä';

  @override
  String get catalogAxisLanguage => 'Kieli';

  @override
  String get catalogAxisSubject => 'Aihe';

  @override
  String get catalogBackToFrontPage => 'Takaisin etusivulle';

  @override
  String get catalogCancelSearch => 'Peruuta haku';

  @override
  String get catalogClearSearch => 'Tyhjennä haku';

  @override
  String get catalogDropKind => 'Poista tyyppi';

  @override
  String get catalogDropLanguage => 'Poista kieli';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source tarjoaa $kind ja kohteita kielellä $language. Mutta ei mitään, joka on molempia.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Ei $kind kielellä $language';
  }

  @override
  String get catalogErrorNetwork => 'Tarkista yhteys ja yritä uudelleen.';

  @override
  String catalogFailBusy(String source) {
    return '$source on juuri nyt kiireinen.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source ei enää tarjoa $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ei avannut $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source pyytää kirjautumista, jota tämä sovellus ei vielä osaa.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host vastasi jollakin, jota tämä sovellus ei osannut lukea.';
  }

  @override
  String get catalogFrontPage => 'etusivua';

  @override
  String get catalogGroupEverythingElse => 'Kaikki muut';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kohdetta tällä näytöllä. Ryhmittely: $axis',
      one: '$count kohde tällä näytöllä. Ryhmittely: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb on tyhjä.';
  }

  @override
  String get catalogMoreFromSource => 'Lisää tästä luettelosta';

  @override
  String get catalogMoreInformation => 'Lisätiedot';

  @override
  String get catalogNothingToAcquire => 'Ei ladattavia muotoja saatavilla';

  @override
  String catalogNothingToShow(String source) {
    return '$source ei julkaissut mitään näytettävää.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source julkaisi tämän vain muodossa $format, jota tämä sovellus ei osaa avata.';
  }

  @override
  String get catalogOtherFormats => 'Muut muodot';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Tämä sovellus rajaa vain tämän näkymän kohteet. Muu luettelo pysyy ennallaan.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source vastaa tähän itse, joten koko luettelo rajataan.';
  }

  @override
  String get catalogPillAnyKind => 'Mitä tahansa';

  @override
  String get catalogPillAnyLanguage => 'Kaikki kielet';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Laji · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Kieli · $language';
  }

  @override
  String get catalogRemoveSource => 'Poista';

  @override
  String catalogResultsFor(String query) {
    return 'Tulokset haulle ”$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · ei vastaa tänään';
  }

  @override
  String get catalogSearchHint => 'Hae tästä luettelosta';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Luettelossa $source ei ole mitään, joka vastaisi hakua ”$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Hae';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source on jo listassasi';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n / $total tällä näytöllä',
      one: '$n / $total tällä näytöllä',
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
      'wayIn': 'kohteet kielellä $language luettelosta $source osiossa $wayIn',
      'crumb': '$crumb · vain kielellä $language, luettelon mukaan',
      'search': '$source etsi hakusanaa ”$query” kohteesta $kind',
      'other': 'Yksi kieli, yksi tiedostotyyppi: luettelo itse sanoo niin.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · luettelon oma järjestys';
  }

  @override
  String get catalogSwitcherTitle => 'Luettelot';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source – etusivu';
  }

  @override
  String get catalogTryAgain => 'Yritä uudelleen';

  @override
  String catalogVisitWebsite(String source) {
    return 'Avaa $source';
  }

  @override
  String get collectionActionEdit => 'Muokkaa tietoja';

  @override
  String get collectionFabOpenActions => 'Avaa lisäysasetukset';

  @override
  String get collectionFilterAll => 'Kaikki';

  @override
  String get collectionOfflineMode => 'Offline-tila';

  @override
  String get collectionSearchHint => 'Hae';

  @override
  String get collectionSortTooltip => 'Lajittele';

  @override
  String get commonCancel => 'Peruuta';

  @override
  String get commonDownloadFailedRetry =>
      'Lataus epäonnistui. Yritä uudelleen kaksoisnapauttamalla.';

  @override
  String get commonError => 'Virhe';

  @override
  String get commonGotIt => 'Selvä';

  @override
  String get commonLoading => 'Ladataan...';

  @override
  String get commonRetry => 'Yritä uudelleen';

  @override
  String get commonUnknown => 'Tuntematon';

  @override
  String get guidanceNextStep => 'Seuraava';

  @override
  String get guidancePreviousStep => 'Takaisin';

  @override
  String get guidanceSkip => 'Ohita';

  @override
  String get helpFaq => 'Usein kysyttyä';

  @override
  String get helpFaqNoResults => 'Vastaavia kysymyksiä ei löytynyt.';

  @override
  String get helpFaqSearchHint => 'Hae kysymyksiä...';

  @override
  String get helpTitle => 'Ohje';

  @override
  String get monetizationPaywallError =>
      'Jotain meni pieleen. Yritä uudelleen.';

  @override
  String get monetizationPaywallPurchaseButton => 'Avaa';

  @override
  String get monetizationPaywallRestoreButton => 'Palauta ostos';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Tervetuloa takaisin. Kaikki on taas avattu.';

  @override
  String get monetizationPaywallStoreRetry => 'Yritä uudelleen';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Ostomahdollisuuksia ei voitu ladata. Yritä uudelleen.';

  @override
  String get monetizationPaywallSubscribeButton => 'Tilaa';

  @override
  String get monetizationPaywallSubtitle => 'Yksi ostos, ikuisesti sinun';

  @override
  String get monetizationPaywallTitle => 'Avaa kaikki';

  @override
  String get monetizationRestoreNotFoundToast => 'Ostosta ei löydy';

  @override
  String get monetizationRestorePurchasesAction => 'Palauta ostokset';

  @override
  String get monetizationRestoreSuccessToast => 'Ostos palautettu';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Ilmainen';

  @override
  String get monetizationStatusLabel => 'Tila';

  @override
  String get monetizationStatusUnlocked => 'Avattu';

  @override
  String get monetizationUnlockNudgeBody => 'Avaa kaikki kertaostoksella.';

  @override
  String get monetizationUnlockNudgeCta => 'Avaa';

  @override
  String get monetizationUnlockNudgeDismiss => 'Ei nyt';

  @override
  String get monetizationUnlockNudgeTitle => 'Piditkö siitä?';

  @override
  String get viewerCloseTooltip => 'Sulje';

  @override
  String get viewerContentsTooltip => 'Sisältö';

  @override
  String get viewerNextSectionTooltip => 'Seuraava osio';

  @override
  String get viewerNextUnitTooltip => 'Seuraava sivu';

  @override
  String get viewerPreviousSectionTooltip => 'Edellinen osio';

  @override
  String get viewerPreviousUnitTooltip => 'Edellinen sivu';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Asetukset';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Sivu $current/$total';
  }
}
