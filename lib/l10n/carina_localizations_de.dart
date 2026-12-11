// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class CarinaLocalizationsDe extends CarinaLocalizations {
  CarinaLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Trotzdem hinzufügen';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Öffne \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dieses Element entspricht einem bereits in deiner Sammlung.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dieses Element befindet sich bereits in deiner Sammlung.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dieses Element könnte sich bereits in deiner Sammlung befinden.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Bereits in deiner Sammlung';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plattform nicht unterstützt';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Bitte aktivieren Sie den Speicherzugriff in den Einstellungen';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Speicherzugriff ist erforderlich, um Elemente hinzuzufügen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.';

  @override
  String get catalogAddSourceAction => 'Hinzufügen';

  @override
  String get catalogAddSourceHint => 'Adresse';

  @override
  String get catalogAddSourceTitle => 'Katalog hinzufügen';

  @override
  String get catalogAddSourceUnreachable =>
      'Diese Adresse hat nicht geantwortet.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Sprache';

  @override
  String get catalogAxisSubject => 'Thema';

  @override
  String get catalogBackToFrontPage => 'Zurück zur Startseite';

  @override
  String get catalogCancelSearch => 'Suche abbrechen';

  @override
  String get catalogClearSearch => 'Suche zurücksetzen';

  @override
  String get catalogDropKind => 'Art entfernen';

  @override
  String get catalogDropLanguage => 'Sprache entfernen';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source hat $kind und hat Elemente auf $language. Aber nichts, was beides ist.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Keine $kind auf $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Überprüfen Sie Ihre Verbindung und versuchen Sie es erneut.';

  @override
  String catalogFailBusy(String source) {
    return '$source ist gerade ausgelastet.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source hat $what nicht mehr.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source hat $what nicht geöffnet.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source verlangt eine Anmeldung, die diese App noch nicht leisten kann.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host hat etwas geantwortet, das diese App nicht lesen konnte.';
  }

  @override
  String get catalogFrontPage => 'die Startseite';

  @override
  String get catalogGroupEverythingElse => 'Alles Übrige';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente auf diesem Bildschirm, nach $axis',
      one: '$count Element auf diesem Bildschirm, nach $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'In $crumb ist nichts.';
  }

  @override
  String get catalogMoreFromSource => 'Mehr aus diesem Katalog';

  @override
  String get catalogMoreInformation => 'Weitere Angaben';

  @override
  String get catalogNothingToAcquire => 'Keine Downloadformate verfügbar';

  @override
  String catalogNothingToShow(String source) {
    return '$source hat nichts zum Anzeigen veröffentlicht.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source hat dies nur als $format veröffentlicht, und dieses Format kann diese App nicht öffnen.';
  }

  @override
  String get catalogOtherFormats => 'Weitere Formate';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Diese App grenzt nur die Elemente auf diesem Bildschirm ein. Der übrige Katalog bleibt unverändert.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source beantwortet das selbst, dadurch wird der ganze Katalog eingegrenzt.';
  }

  @override
  String get catalogPillAnyKind => 'Alles';

  @override
  String get catalogPillAnyLanguage => 'Alle Sprachen';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Art · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Sprache · $language';
  }

  @override
  String get catalogRemoveSource => 'Entfernen';

  @override
  String catalogResultsFor(String query) {
    return 'Ergebnisse für „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · antwortet heute nicht';
  }

  @override
  String get catalogSearchHint => 'In diesem Katalog suchen';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'In $source gibt es nichts zu „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Suchen';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source ist bereits in Ihrer Liste';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n von $total auf diesem Bildschirm',
      one: '$n von $total auf diesem Bildschirm',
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
      'wayIn': 'Elemente auf $language von $source in $wayIn',
      'crumb': '$crumb · nur auf $language, laut Katalog',
      'search': '$source hat seine $kind nach „$query“ durchsucht',
      'other': 'Eine Sprache, ein Dateityp: das sagt der Katalog selbst.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · die Reihenfolge des Katalogs';
  }

  @override
  String get catalogSwitcherTitle => 'Kataloge';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Startseite von $source';
  }

  @override
  String get catalogTryAgain => 'Erneut versuchen';

  @override
  String catalogVisitWebsite(String source) {
    return '$source besuchen';
  }

  @override
  String get collectionActionEdit => 'Details bearbeiten';

  @override
  String get collectionFabOpenActions => 'Hinzufügen-Optionen öffnen';

  @override
  String get collectionFilterAll => 'Alle';

  @override
  String get collectionOfflineMode => 'Offline-Modus';

  @override
  String get collectionSearchHint => 'Suchen';

  @override
  String get collectionSortTooltip => 'Sortieren';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonDownloadFailedRetry =>
      'Download fehlgeschlagen. Zum Wiederholen doppeltippen.';

  @override
  String get commonError => 'Fehler';

  @override
  String get commonGotIt => 'Verstanden';

  @override
  String get commonLoading => 'Wird geladen…';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonUnknown => 'Unbekannt';

  @override
  String get guidanceNextStep => 'Weiter';

  @override
  String get guidancePreviousStep => 'Zurück';

  @override
  String get guidanceSkip => 'Überspringen';

  @override
  String get helpFaq => 'Häufige Fragen';

  @override
  String get helpFaqNoResults => 'Keine passenden Fragen gefunden.';

  @override
  String get helpFaqSearchHint => 'Fragen durchsuchen...';

  @override
  String get helpTitle => 'Hilfe';

  @override
  String get monetizationPaywallError =>
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.';

  @override
  String get monetizationPaywallPurchaseButton => 'Freischalten';

  @override
  String get monetizationPaywallRestoreButton => 'Kauf wiederherstellen';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Willkommen zurück. Alles ist wieder freigeschaltet.';

  @override
  String get monetizationPaywallStoreRetry => 'Erneut versuchen';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Kaufoptionen konnten nicht geladen werden. Bitte versuche es erneut.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonnieren';

  @override
  String get monetizationPaywallSubtitle => 'Einmal kaufen, für immer behalten';

  @override
  String get monetizationPaywallTitle => 'Alles freischalten';

  @override
  String get monetizationRestoreNotFoundToast => 'Kein Kauf gefunden';

  @override
  String get monetizationRestorePurchasesAction => 'Käufe wiederherstellen';

  @override
  String get monetizationRestoreSuccessToast => 'Kauf wiederhergestellt';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Kostenlos';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Freigeschaltet';

  @override
  String get monetizationUnlockNudgeBody =>
      'Schalte alles mit einem einmaligen Kauf frei.';

  @override
  String get monetizationUnlockNudgeCta => 'Freischalten';

  @override
  String get monetizationUnlockNudgeDismiss => 'Nicht jetzt';

  @override
  String get monetizationUnlockNudgeTitle => 'Hat es dir gefallen?';

  @override
  String get viewerCloseTooltip => 'Schließen';

  @override
  String get viewerContentsTooltip => 'Inhalt';

  @override
  String get viewerNextSectionTooltip => 'Nächster Abschnitt';

  @override
  String get viewerNextUnitTooltip => 'Nächste Seite';

  @override
  String get viewerPreviousSectionTooltip => 'Vorheriger Abschnitt';

  @override
  String get viewerPreviousUnitTooltip => 'Vorherige Seite';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Einstellungen';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Seite $current von $total';
  }
}
