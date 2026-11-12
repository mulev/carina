// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class CarinaLocalizationsHu extends CarinaLocalizations {
  CarinaLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Hozzáadás mindenképpen';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Megnyitás: \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ez az elem egyezik egy már meglévővel a gyűjteményedben.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ez az elem már megtalálható a gyűjteményedben.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ez az elem talán már megtalálható a gyűjteményedben.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Már szerepel a gyűjteményedben';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'A platform nem támogatott';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Engedélyezze a tárolási jogosultságot a beállításokban';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Tárolási engedély szükséges az elemek hozzáadásához';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Valami hiba történt. Kérjük, próbáld újra.';

  @override
  String get catalogAddSourceAction => 'Hozzáadás';

  @override
  String get catalogAddSourceHint => 'Cím';

  @override
  String get catalogAddSourceTitle => 'Katalógus hozzáadása';

  @override
  String get catalogAddSourceUnreachable => 'Ez a cím nem válaszolt.';

  @override
  String get catalogAxisAuthor => 'Szerző';

  @override
  String get catalogAxisLanguage => 'Nyelv';

  @override
  String get catalogAxisSubject => 'Téma';

  @override
  String get catalogBackToFrontPage => 'Vissza a nyitóoldalra';

  @override
  String get catalogCancelSearch => 'Keresés megszakítása';

  @override
  String get catalogClearSearch => 'Keresés törlése';

  @override
  String get catalogDropKind => 'Típus törlése';

  @override
  String get catalogDropLanguage => 'Nyelv törlése';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'A(z) $source kínál $kind és $language nyelvű elemeket is. De olyat nem, ami mindkettő.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Nincs $kind $language nyelven';
  }

  @override
  String get catalogErrorNetwork =>
      'Ellenőrizze a kapcsolatot, és próbálja újra.';

  @override
  String catalogFailBusy(String source) {
    return 'A(z) $source éppen elfoglalt.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return 'A(z) $source már nem kínálja ezt: $what';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return 'A(z) $source nem nyitotta meg ezt: $what';
  }

  @override
  String catalogFailSignIn(String source) {
    return 'A(z) $source bejelentkezést kér, amit ez az alkalmazás még nem tud megadni.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return 'A(z) $host olyasmit válaszolt, amit ez az alkalmazás nem tudott elolvasni.';
  }

  @override
  String get catalogFrontPage => 'a nyitóoldal';

  @override
  String get catalogGroupEverythingElse => 'Minden más';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elem ezen a képernyőn, $axis szerint',
      one: '$count elem ezen a képernyőn, $axis szerint',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'A(z) $crumb üres.';
  }

  @override
  String get catalogMoreFromSource => 'Több ebből a katalógusból';

  @override
  String get catalogMoreInformation => 'További adatok';

  @override
  String get catalogNothingToAcquire => 'Nincs elérhető letöltési formátum';

  @override
  String catalogNothingToShow(String source) {
    return 'A(z) $source nem tett közzé megjeleníthetőt.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return 'A(z) $source csak $format formátumban tette közzé ezt, amelyet ez az alkalmazás nem tud megnyitni.';
  }

  @override
  String get catalogOtherFormats => 'Más formátumok';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ez az alkalmazás csak ezen a képernyőn szűkíti az elemeket. A katalógus többi része változatlan.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return 'Erre maga a(z) $source válaszol, így az egész katalógus szűkül.';
  }

  @override
  String get catalogPillAnyKind => 'Bármi';

  @override
  String get catalogPillAnyLanguage => 'Bármely nyelv';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Típus · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Nyelv · $language';
  }

  @override
  String get catalogRemoveSource => 'Eltávolítás';

  @override
  String catalogResultsFor(String query) {
    return 'Találatok: „$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · ma nem válaszol';
  }

  @override
  String get catalogSearchHint => 'Keresés ebben a katalógusban';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'A(z) $source katalógusban semmi sem felel meg a(z) „$query” kifejezésnek.';
  }

  @override
  String get catalogSearchTooltip => 'Keresés';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source már szerepel a listájában';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n / $total ezen a képernyőn',
      one: '$n / $total ezen a képernyőn',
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
      'wayIn': '$language nyelvű elemek a(z) $source katalógusból, $wayIn',
      'crumb': '$crumb · a katalógus szerint csak $language nyelven',
      'search': 'A(z) $source a(z) „$query” kifejezést kereste a $kind között',
      'other': 'Egy nyelv, egy fájltípus: ezt maga a katalógus mondja.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · a katalógus saját sorrendje';
  }

  @override
  String get catalogSwitcherTitle => 'Katalógusok';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source kezdőlapja';
  }

  @override
  String get catalogTryAgain => 'Újra';

  @override
  String catalogVisitWebsite(String source) {
    return '$source megnyitása';
  }

  @override
  String get collectionActionEdit => 'Részletek szerkesztése';

  @override
  String get collectionFabOpenActions => 'Hozzáadási lehetőségek megnyitása';

  @override
  String get collectionFilterAll => 'Összes';

  @override
  String get collectionOfflineMode => 'Offline mód';

  @override
  String get collectionSearchHint => 'Keresés';

  @override
  String get collectionSortTooltip => 'Rendezés';

  @override
  String get commonCancel => 'Mégse';

  @override
  String get commonDownloadFailedRetry =>
      'A letöltés nem sikerült. Koppintson duplán az újrapróbálkozáshoz.';

  @override
  String get commonError => 'Hiba';

  @override
  String get commonGotIt => 'Értem';

  @override
  String get commonLoading => 'Betöltés...';

  @override
  String get commonRetry => 'Újrapróbálás';

  @override
  String get commonUnknown => 'Ismeretlen';

  @override
  String get guidanceNextStep => 'Tovább';

  @override
  String get guidancePreviousStep => 'Vissza';

  @override
  String get guidanceSkip => 'Kihagyás';

  @override
  String get helpFaq => 'Gyakori kérdések';

  @override
  String get helpFaqNoResults => 'Nem található egyező kérdés.';

  @override
  String get helpFaqSearchHint => 'Kérdések keresése...';

  @override
  String get helpTitle => 'Súgó';

  @override
  String get monetizationPaywallError =>
      'Valami hiba történt. Kérjük, próbáld újra.';

  @override
  String get monetizationPaywallPurchaseButton => 'Feloldás';

  @override
  String get monetizationPaywallRestoreButton => 'Vásárlás visszaállítása';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Üdv újra. Minden ismét fel van oldva.';

  @override
  String get monetizationPaywallStoreRetry => 'Újra';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'A vásárlási lehetőségek nem tölthetők be. Kérjük, próbálja újra.';

  @override
  String get monetizationPaywallSubscribeButton => 'Előfizetés';

  @override
  String get monetizationPaywallSubtitle => 'Egyszeri vásárlás, örökre a tiéd';

  @override
  String get monetizationPaywallTitle => 'Oldj fel mindent';

  @override
  String get monetizationRestoreNotFoundToast => 'Nem található vásárlás';

  @override
  String get monetizationRestorePurchasesAction => 'Vásárlások visszaállítása';

  @override
  String get monetizationRestoreSuccessToast => 'Vásárlás visszaállítva';

  @override
  String get monetizationSectionTitle => 'Prémium';

  @override
  String get monetizationStatusFree => 'Ingyenes';

  @override
  String get monetizationStatusLabel => 'Állapot';

  @override
  String get monetizationStatusUnlocked => 'Feloldva';

  @override
  String get monetizationUnlockNudgeBody =>
      'Oldj fel mindent egyetlen vásárlással.';

  @override
  String get monetizationUnlockNudgeCta => 'Feloldás';

  @override
  String get monetizationUnlockNudgeDismiss => 'Most nem';

  @override
  String get monetizationUnlockNudgeTitle => 'Tetszett?';

  @override
  String get viewerCloseTooltip => 'Bezárás';

  @override
  String get viewerContentsTooltip => 'Tartalom';

  @override
  String get viewerNextSectionTooltip => 'Következő szakasz';

  @override
  String get viewerNextUnitTooltip => 'Következő oldal';

  @override
  String get viewerPreviousSectionTooltip => 'Előző szakasz';

  @override
  String get viewerPreviousUnitTooltip => 'Előző oldal';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Beállítások';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$current. oldal, összesen $total';
  }
}
