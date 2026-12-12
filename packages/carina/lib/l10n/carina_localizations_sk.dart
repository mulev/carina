// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovak (`sk`).
class CarinaLocalizationsSk extends CarinaLocalizations {
  CarinaLocalizationsSk([String locale = 'sk']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Pridať aj tak';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Otvoriť \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Táto položka zodpovedá jednej, ktorú už máte vo svojej zbierke.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Táto položka sa už nachádza vo vašej zbierke.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Táto položka sa možno už nachádza vo vašej zbierke.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Už vo vašej zbierke';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nie je podporovaná';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Povoľte prístup k úložisku v nastaveniach';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Na pridávanie položiek je potrebný prístup k úložisku';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Niečo sa pokazilo. Skúste to prosím znova.';

  @override
  String get catalogAddSourceAction => 'Pridať';

  @override
  String get catalogAddSourceHint => 'Adresa';

  @override
  String get catalogAddSourceTitle => 'Pridať katalóg';

  @override
  String get catalogAddSourceUnreachable => 'Táto adresa neodpovedala.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Jazyk';

  @override
  String get catalogAxisSubject => 'Téma';

  @override
  String get catalogBackToFrontPage => 'Späť na úvodnú stránku';

  @override
  String get catalogCancelSearch => 'Zrušiť vyhľadávanie';

  @override
  String get catalogClearSearch => 'Vymazať vyhľadávanie';

  @override
  String get catalogDropKind => 'Zrušiť typ';

  @override
  String get catalogDropLanguage => 'Zrušiť jazyk';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source má $kind a má položky v jazyku $language. Ale nič, čo by bolo oboje.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Žiadne $kind v jazyku $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Skontrolujte pripojenie a skúste to znova.';

  @override
  String catalogFailBusy(String source) {
    return '$source je práve zaneprázdnený.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source už neponúka $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source neotvoril $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source žiada prihlásenie, ktoré táto aplikácia zatiaľ nevie poskytnúť.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host odpovedal niečím, čo táto aplikácia nedokázala prečítať.';
  }

  @override
  String get catalogFrontPage => 'úvodnú stránku';

  @override
  String get catalogGroupEverythingElse => 'Všetko ostatné';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count položiek na tejto obrazovke. Zoskupenie: $axis',
      many: '$count položky na tejto obrazovke. Zoskupenie: $axis',
      few: '$count položky na tejto obrazovke. Zoskupenie: $axis',
      one: '$count položka na tejto obrazovke. Zoskupenie: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'V $crumb nič nie je.';
  }

  @override
  String get catalogMoreFromSource => 'Ďalšie z tohto katalógu';

  @override
  String get catalogMoreInformation => 'Ďalšie informácie';

  @override
  String get catalogNothingToAcquire =>
      'Žiadne formáty na stiahnutie nie sú dostupné';

  @override
  String catalogNothingToShow(String source) {
    return '$source nezverejnil nič na zobrazenie.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source to zverejnil len vo formáte $format, ktorý táto aplikácia neotvorí.';
  }

  @override
  String get catalogOtherFormats => 'Ďalšie formáty';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Táto aplikácia zúži položky len na tejto obrazovke. Zvyšok katalógu zostáva rovnaký.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source si na to odpovie sám, takže sa zúži celý katalóg.';
  }

  @override
  String get catalogPillAnyKind => 'Čokoľvek';

  @override
  String get catalogPillAnyLanguage => 'Všetky jazyky';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Druh · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Jazyk · $language';
  }

  @override
  String get catalogRemoveSource => 'Odstrániť';

  @override
  String catalogResultsFor(String query) {
    return 'Výsledky pre „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · dnes neodpovedá';
  }

  @override
  String get catalogSearchHint => 'Hľadať v tomto katalógu';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'V katalógu $source nič nezodpovedá dopytu „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Hľadať';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source je už vo vašom zozname';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n z $total na tejto obrazovke',
      many: '$n z $total na tejto obrazovke',
      few: '$n z $total na tejto obrazovke',
      one: '$n z $total na tejto obrazovke',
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
      'wayIn': 'položky v jazyku $language z katalógu $source v sekcii $wayIn',
      'crumb': '$crumb · len v jazyku $language, podľa katalógu',
      'search': '$source hľadal „$query“ medzi svojimi $kind',
      'other': 'Jeden jazyk, jeden typ súboru: hovorí to sám katalóg.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · vlastné poradie katalógu';
  }

  @override
  String get catalogSwitcherTitle => 'Katalógy';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Úvodná stránka – $source';
  }

  @override
  String get catalogTryAgain => 'Skúsiť znova';

  @override
  String catalogVisitWebsite(String source) {
    return 'Otvoriť $source';
  }

  @override
  String get collectionActionEdit => 'Upraviť podrobnosti';

  @override
  String get collectionFabOpenActions => 'Otvoriť možnosti pridania';

  @override
  String get collectionFilterAll => 'Všetky';

  @override
  String get collectionOfflineMode => 'Offline režim';

  @override
  String get collectionSearchHint => 'Hľadať';

  @override
  String get collectionSortTooltip => 'Zoradiť';

  @override
  String get commonCancel => 'Zrušiť';

  @override
  String get commonDownloadFailedRetry =>
      'Sťahovanie zlyhalo. Dvojitým ťuknutím to skúste znova.';

  @override
  String get commonError => 'Chyba';

  @override
  String get commonGotIt => 'Rozumiem';

  @override
  String get commonLoading => 'Načítavanie...';

  @override
  String get commonRetry => 'Skúsiť znova';

  @override
  String get commonUnknown => 'Neznámy';

  @override
  String get guidanceNextStep => 'Ďalej';

  @override
  String get guidancePreviousStep => 'Späť';

  @override
  String get guidanceSkip => 'Preskočiť';

  @override
  String get helpFaq => 'Časté otázky';

  @override
  String get helpFaqNoResults => 'Nenašli sa žiadne zodpovedajúce otázky.';

  @override
  String get helpFaqSearchHint => 'Hľadať otázky...';

  @override
  String get helpTitle => 'Pomocník';

  @override
  String get monetizationPaywallError =>
      'Niečo sa pokazilo. Skúste to prosím znova.';

  @override
  String get monetizationPaywallPurchaseButton => 'Odomknúť';

  @override
  String get monetizationPaywallRestoreButton => 'Obnoviť nákup';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Vitajte späť. Všetko je opäť odomknuté.';

  @override
  String get monetizationPaywallStoreRetry => 'Skúsiť znova';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Možnosti nákupu sa nedali načítať. Skúste to prosím znovu.';

  @override
  String get monetizationPaywallSubscribeButton => 'Predplatiť';

  @override
  String get monetizationPaywallSubtitle => 'Jeden nákup, navždy váš';

  @override
  String get monetizationPaywallTitle => 'Odomknite všetko';

  @override
  String get monetizationRestoreNotFoundToast => 'Žiadny nákup sa nenašiel';

  @override
  String get monetizationRestorePurchasesAction => 'Obnoviť nákupy';

  @override
  String get monetizationRestoreSuccessToast => 'Nákup obnovený';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Zadarmo';

  @override
  String get monetizationStatusLabel => 'Stav';

  @override
  String get monetizationStatusUnlocked => 'Odomknuté';

  @override
  String get monetizationUnlockNudgeBody =>
      'Odomknite všetko jednorazovým nákupom.';

  @override
  String get monetizationUnlockNudgeCta => 'Odomknúť';

  @override
  String get monetizationUnlockNudgeDismiss => 'Teraz nie';

  @override
  String get monetizationUnlockNudgeTitle => 'Páčilo sa vám to?';

  @override
  String get viewerCloseTooltip => 'Zatvoriť';

  @override
  String get viewerContentsTooltip => 'Obsah';

  @override
  String get viewerNextSectionTooltip => 'Ďalší oddiel';

  @override
  String get viewerNextUnitTooltip => 'Ďalšia strana';

  @override
  String get viewerPreviousSectionTooltip => 'Predchádzajúci oddiel';

  @override
  String get viewerPreviousUnitTooltip => 'Predchádzajúca strana';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Nastavenia';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Strana $current z $total';
  }
}
