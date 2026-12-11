// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Estonian (`et`).
class CarinaLocalizationsEt extends CarinaLocalizations {
  CarinaLocalizationsEt([String locale = 'et']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Lisa ikkagi';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Ava \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'See üksus kattub juba kogus oleva üksusega.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'See üksus on juba sinu kogus.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'See üksus on võib-olla juba sinu kogus.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Juba sinu kogus';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platvorm ei ole toetatud';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Luba salvestusluba seadetes';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Üksuste lisamiseks on vaja salvestusruumi luba';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Midagi läks valesti. Palun proovige uuesti.';

  @override
  String get catalogAddSourceAction => 'Lisa';

  @override
  String get catalogAddSourceHint => 'Aadress';

  @override
  String get catalogAddSourceTitle => 'Lisa kataloog';

  @override
  String get catalogAddSourceUnreachable => 'See aadress ei vastanud.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Keel';

  @override
  String get catalogAxisSubject => 'Teema';

  @override
  String get catalogBackToFrontPage => 'Tagasi avalehele';

  @override
  String get catalogCancelSearch => 'Tühista otsing';

  @override
  String get catalogClearSearch => 'Tühjenda otsing';

  @override
  String get catalogDropKind => 'Eemalda liik';

  @override
  String get catalogDropLanguage => 'Eemalda keel';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source pakub $kind ja ka üksusi $language keeles. Aga mitte midagi, mis oleks mõlemat korraga.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Pole $kind $language keeles';
  }

  @override
  String get catalogErrorNetwork => 'Kontrollige ühendust ja proovige uuesti.';

  @override
  String catalogFailBusy(String source) {
    return '$source on praegu hõivatud.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source ei paku enam $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ei avanud $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source küsib sisselogimist, mida see rakendus veel ei oska.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host vastas millegagi, mida see rakendus lugeda ei suutnud.';
  }

  @override
  String get catalogFrontPage => 'avalehte';

  @override
  String get catalogGroupEverythingElse => 'Kõik ülejäänud';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count üksust sellel ekraanil. Rühmitus: $axis',
      one: '$count üksus sellel ekraanil. Rühmitus: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb on tühi.';
  }

  @override
  String get catalogMoreFromSource => 'Veel sellest kataloogist';

  @override
  String get catalogMoreInformation => 'Lisateave';

  @override
  String get catalogNothingToAcquire => 'Allalaadimise formaadid puuduvad';

  @override
  String catalogNothingToShow(String source) {
    return '$source ei avaldanud midagi, mida näidata.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source avaldas selle ainult vormingus $format, mida see rakendus avada ei oska.';
  }

  @override
  String get catalogOtherFormats => 'Muud vormingud';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'See rakendus kitsendab ainult selle ekraani üksusi. Ülejäänud kataloog jääb samaks.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source vastab sellele ise, nii kitseneb kogu kataloog.';
  }

  @override
  String get catalogPillAnyKind => 'Kõik';

  @override
  String get catalogPillAnyLanguage => 'Kõik keeled';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Liik · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Keel · $language';
  }

  @override
  String get catalogRemoveSource => 'Eemalda';

  @override
  String catalogResultsFor(String query) {
    return 'Tulemused päringule „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · täna ei vasta';
  }

  @override
  String get catalogSearchHint => 'Otsi sellest kataloogist';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Kataloogis $source ei vasta miski päringule „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Otsi';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source on juba sinu loendis';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n / $total sellel ekraanil',
      one: '$n / $total sellel ekraanil',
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
      'wayIn': 'üksused keeles $language kataloogist $source jaotises $wayIn',
      'crumb': '$crumb · ainult keeles $language, kataloogi järgi',
      'search': '$source otsis oma $kind seast „$query“',
      'other': 'Üks keel, üks failitüüp: nii ütleb kataloog ise.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · kataloogi enda järjestus';
  }

  @override
  String get catalogSwitcherTitle => 'Kataloogid';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source avaleht';
  }

  @override
  String get catalogTryAgain => 'Proovi uuesti';

  @override
  String catalogVisitWebsite(String source) {
    return 'Külasta $source';
  }

  @override
  String get collectionActionEdit => 'Muuda üksikasju';

  @override
  String get collectionFabOpenActions => 'Ava lisamise valikud';

  @override
  String get collectionFilterAll => 'Kõik';

  @override
  String get collectionOfflineMode => 'Võrguühenduseta';

  @override
  String get collectionSearchHint => 'Otsi';

  @override
  String get collectionSortTooltip => 'Sorteeri';

  @override
  String get commonCancel => 'Tühista';

  @override
  String get commonDownloadFailedRetry =>
      'Allalaadimine ebaõnnestus. Uuesti proovimiseks tehke topeltpuudutus.';

  @override
  String get commonError => 'Viga';

  @override
  String get commonGotIt => 'Selge';

  @override
  String get commonLoading => 'Laadimine...';

  @override
  String get commonRetry => 'Proovi uuesti';

  @override
  String get commonUnknown => 'Tundmatu';

  @override
  String get guidanceNextStep => 'Järgmine';

  @override
  String get guidancePreviousStep => 'Tagasi';

  @override
  String get guidanceSkip => 'Jäta vahele';

  @override
  String get helpFaq => 'KKK';

  @override
  String get helpFaqNoResults => 'Sobivaid küsimusi ei leitud.';

  @override
  String get helpFaqSearchHint => 'Otsi küsimusi...';

  @override
  String get helpTitle => 'Abi';

  @override
  String get monetizationPaywallError =>
      'Midagi läks valesti. Palun proovige uuesti.';

  @override
  String get monetizationPaywallPurchaseButton => 'Ava';

  @override
  String get monetizationPaywallRestoreButton => 'Taasta ost';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Tere tulemast tagasi. Kõik on taas avatud.';

  @override
  String get monetizationPaywallStoreRetry => 'Proovi uuesti';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Ostuvõimalusi ei õnnestunud laadida. Palun proovi uuesti.';

  @override
  String get monetizationPaywallSubscribeButton => 'Telli';

  @override
  String get monetizationPaywallSubtitle => 'Üks ost, sinu omaks jäädavalt';

  @override
  String get monetizationPaywallTitle => 'Ava kõik';

  @override
  String get monetizationRestoreNotFoundToast => 'Ostu ei leitud';

  @override
  String get monetizationRestorePurchasesAction => 'Taasta ostud';

  @override
  String get monetizationRestoreSuccessToast => 'Ost taastatud';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Tasuta';

  @override
  String get monetizationStatusLabel => 'Olek';

  @override
  String get monetizationStatusUnlocked => 'Avatud';

  @override
  String get monetizationUnlockNudgeBody => 'Ava kõik ühekordse ostuga.';

  @override
  String get monetizationUnlockNudgeCta => 'Ava';

  @override
  String get monetizationUnlockNudgeDismiss => 'Mitte praegu';

  @override
  String get monetizationUnlockNudgeTitle => 'Meeldis?';

  @override
  String get viewerCloseTooltip => 'Sulge';

  @override
  String get viewerContentsTooltip => 'Sisukord';

  @override
  String get viewerNextSectionTooltip => 'Järgmine jaotis';

  @override
  String get viewerNextUnitTooltip => 'Järgmine leht';

  @override
  String get viewerPreviousSectionTooltip => 'Eelmine jaotis';

  @override
  String get viewerPreviousUnitTooltip => 'Eelmine leht';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Seaded';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Lehekülg $current / $total';
  }
}
