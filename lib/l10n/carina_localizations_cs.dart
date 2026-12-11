// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class CarinaLocalizationsCs extends CarinaLocalizations {
  CarinaLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Přidat i tak';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Otevřít \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Tato položka odpovídá položce, kterou již máte ve sbírce.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Tato položka je již ve vaší sbírce.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Tato položka možná již je ve vaší sbírce.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Již ve vaší sbírce';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma není podporována';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Povolte oprávnění k úložišti v nastavení';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Oprávnění k úložišti je vyžadováno pro přidání položek';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Něco se pokazilo. Prosím zkuste to znovu.';

  @override
  String get catalogAddSourceAction => 'Přidat';

  @override
  String get catalogAddSourceHint => 'Adresa';

  @override
  String get catalogAddSourceTitle => 'Přidat katalog';

  @override
  String get catalogAddSourceUnreachable => 'Tato adresa neodpověděla.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Jazyk';

  @override
  String get catalogAxisSubject => 'Téma';

  @override
  String get catalogBackToFrontPage => 'Zpět na úvodní stránku';

  @override
  String get catalogCancelSearch => 'Zrušit vyhledávání';

  @override
  String get catalogClearSearch => 'Vymazat dotaz';

  @override
  String get catalogDropKind => 'Zrušit typ';

  @override
  String get catalogDropLanguage => 'Zrušit jazyk';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source má $kind a má položky v jazyce $language. Ale nic, co by bylo obojí.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Žádné $kind v jazyce $language';
  }

  @override
  String get catalogErrorNetwork => 'Zkontrolujte připojení a zkuste to znovu.';

  @override
  String catalogFailBusy(String source) {
    return '$source je právě zaneprázdněný.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source už nenabízí $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source neotevřel $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source chce přihlášení, které tato aplikace zatím neumí.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host odpověděl něčím, co tato aplikace nedokázala přečíst.';
  }

  @override
  String get catalogFrontPage => 'úvodní stránku';

  @override
  String get catalogGroupEverythingElse => 'Vše ostatní';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count položek na této obrazovce. Seskupení: $axis',
      many: '$count položky na této obrazovce. Seskupení: $axis',
      few: '$count položky na této obrazovce. Seskupení: $axis',
      one: '$count položka na této obrazovce. Seskupení: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'V $crumb nic není.';
  }

  @override
  String get catalogMoreFromSource => 'Další z tohoto katalogu';

  @override
  String get catalogMoreInformation => 'Další informace';

  @override
  String get catalogNothingToAcquire =>
      'Žádné formáty ke stažení nejsou dostupné';

  @override
  String catalogNothingToShow(String source) {
    return '$source nezveřejnil nic k zobrazení.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source to zveřejnil jen ve formátu $format, který tato aplikace neotevře.';
  }

  @override
  String get catalogOtherFormats => 'Další formáty';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Tato aplikace zúží položky jen na této obrazovce. Zbytek katalogu zůstává beze změny.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source si na to odpoví sám, takže se zúží celý katalog.';
  }

  @override
  String get catalogPillAnyKind => 'Cokoli';

  @override
  String get catalogPillAnyLanguage => 'Všechny jazyky';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Druh · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Jazyk · $language';
  }

  @override
  String get catalogRemoveSource => 'Odebrat';

  @override
  String catalogResultsFor(String query) {
    return 'Výsledky pro „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · dnes neodpovídá';
  }

  @override
  String get catalogSearchHint => 'Hledat v tomto katalogu';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'V katalogu $source nic neodpovídá dotazu „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Hledat';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source je již ve vašem seznamu';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n z $total na této obrazovce',
      many: '$n z $total na této obrazovce',
      few: '$n z $total na této obrazovce',
      one: '$n z $total na této obrazovce',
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
      'wayIn': 'položky v jazyce $language z katalogu $source v sekci $wayIn',
      'crumb': '$crumb · jen v jazyce $language, podle katalogu',
      'search': '$source hledal „$query“ mezi svými $kind',
      'other': 'Jeden jazyk, jeden typ souboru: říká to sám katalog.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · vlastní pořadí katalogu';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogy';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Úvodní stránka – $source';
  }

  @override
  String get catalogTryAgain => 'Zkusit znovu';

  @override
  String catalogVisitWebsite(String source) {
    return 'Přejít na $source';
  }

  @override
  String get collectionActionEdit => 'Upravit detaily';

  @override
  String get collectionFabOpenActions => 'Otevřít možnosti přidání';

  @override
  String get collectionFilterAll => 'Vše';

  @override
  String get collectionOfflineMode => 'Offline režim';

  @override
  String get collectionSearchHint => 'Hledat';

  @override
  String get collectionSortTooltip => 'Seřadit';

  @override
  String get commonCancel => 'Zrušit';

  @override
  String get commonDownloadFailedRetry =>
      'Stažení se nezdařilo. Dvojitým klepnutím to zkuste znovu.';

  @override
  String get commonError => 'Chyba';

  @override
  String get commonGotIt => 'Rozumím';

  @override
  String get commonLoading => 'Načítání...';

  @override
  String get commonRetry => 'Zkusit znovu';

  @override
  String get commonUnknown => 'Neznámý';

  @override
  String get guidanceNextStep => 'Další';

  @override
  String get guidancePreviousStep => 'Zpět';

  @override
  String get guidanceSkip => 'Přeskočit';

  @override
  String get helpFaq => 'Časté dotazy';

  @override
  String get helpFaqNoResults => 'Nebyly nalezeny žádné odpovídající otázky.';

  @override
  String get helpFaqSearchHint => 'Hledat otázky...';

  @override
  String get helpTitle => 'Nápověda';

  @override
  String get monetizationPaywallError =>
      'Něco se pokazilo. Prosím zkuste to znovu.';

  @override
  String get monetizationPaywallPurchaseButton => 'Odemknout';

  @override
  String get monetizationPaywallRestoreButton => 'Obnovit nákup';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Vítejte zpět. Vše je zase odemčené.';

  @override
  String get monetizationPaywallStoreRetry => 'Zkusit znovu';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Možnosti nákupu nelze načíst. Zkuste to prosím znovu.';

  @override
  String get monetizationPaywallSubscribeButton => 'Předplatit';

  @override
  String get monetizationPaywallSubtitle => 'Jeden nákup, navždy váš';

  @override
  String get monetizationPaywallTitle => 'Odemkněte vše';

  @override
  String get monetizationRestoreNotFoundToast => 'Žádný nákup nenalezen';

  @override
  String get monetizationRestorePurchasesAction => 'Obnovit nákupy';

  @override
  String get monetizationRestoreSuccessToast => 'Nákup obnoven';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Zdarma';

  @override
  String get monetizationStatusLabel => 'Stav';

  @override
  String get monetizationStatusUnlocked => 'Odemčeno';

  @override
  String get monetizationUnlockNudgeBody => 'Odemkněte vše jediným nákupem.';

  @override
  String get monetizationUnlockNudgeCta => 'Odemknout';

  @override
  String get monetizationUnlockNudgeDismiss => 'Teď ne';

  @override
  String get monetizationUnlockNudgeTitle => 'Líbilo se ti?';

  @override
  String get viewerCloseTooltip => 'Zavřít';

  @override
  String get viewerContentsTooltip => 'Obsah';

  @override
  String get viewerNextSectionTooltip => 'Další oddíl';

  @override
  String get viewerNextUnitTooltip => 'Další strana';

  @override
  String get viewerPreviousSectionTooltip => 'Předchozí oddíl';

  @override
  String get viewerPreviousUnitTooltip => 'Předchozí strana';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Nastavení';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Stránka $current z $total';
  }
}
