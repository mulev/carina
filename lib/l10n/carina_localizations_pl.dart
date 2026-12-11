// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class CarinaLocalizationsPl extends CarinaLocalizations {
  CarinaLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Dodaj mimo to';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Otwórz \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ten element pasuje do jednego, który już masz w swojej kolekcji.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ten element jest już w Twojej kolekcji.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ten element być może jest już w Twojej kolekcji.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Już w Twojej kolekcji';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nieobsługiwana';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Włącz uprawnienie do pamięci w ustawieniach';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Uprawnienie do pamięci jest wymagane do dodawania elementów';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get catalogAddSourceAction => 'Dodaj';

  @override
  String get catalogAddSourceHint => 'Adres';

  @override
  String get catalogAddSourceTitle => 'Dodaj katalog';

  @override
  String get catalogAddSourceUnreachable => 'Ten adres nie odpowiedział.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Język';

  @override
  String get catalogAxisSubject => 'Temat';

  @override
  String get catalogBackToFrontPage => 'Wróć na stronę główną';

  @override
  String get catalogCancelSearch => 'Anuluj wyszukiwanie';

  @override
  String get catalogClearSearch => 'Wyczyść wyszukiwanie';

  @override
  String get catalogDropKind => 'Usuń rodzaj';

  @override
  String get catalogDropLanguage => 'Usuń język';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source ma $kind i ma elementy w języku $language. Ale nic, co byłoby jednym i drugim.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Brak $kind w języku $language';
  }

  @override
  String get catalogErrorNetwork => 'Sprawdź połączenie i spróbuj ponownie.';

  @override
  String catalogFailBusy(String source) {
    return '$source jest teraz zajęty.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source nie ma już $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source nie otworzył $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source prosi o logowanie, którego ta aplikacja jeszcze nie potrafi.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host odpowiedział czymś, czego ta aplikacja nie potrafi odczytać.';
  }

  @override
  String get catalogFrontPage => 'strony głównej';

  @override
  String get catalogGroupEverythingElse => 'Cała reszta';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementy na tym ekranie. Grupowanie: $axis',
      many: '$count elementów na tym ekranie. Grupowanie: $axis',
      few: '$count elementy na tym ekranie. Grupowanie: $axis',
      one: '$count element na tym ekranie. Grupowanie: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'W $crumb nic nie ma.';
  }

  @override
  String get catalogMoreFromSource => 'Więcej z tego katalogu';

  @override
  String get catalogMoreInformation => 'Więcej informacji';

  @override
  String get catalogNothingToAcquire => 'Brak dostępnych formatów pobierania';

  @override
  String catalogNothingToShow(String source) {
    return '$source nie opublikował niczego do pokazania.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source opublikował to tylko w formacie $format, którego ta aplikacja nie otworzy.';
  }

  @override
  String get catalogOtherFormats => 'Inne formaty';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ta aplikacja zawęża elementy tylko na tym ekranie. Reszta katalogu pozostaje bez zmian.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source odpowiada na to sam, więc zawężany jest cały katalog.';
  }

  @override
  String get catalogPillAnyKind => 'Wszystko';

  @override
  String get catalogPillAnyLanguage => 'Dowolny język';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Rodzaj · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Język · $language';
  }

  @override
  String get catalogRemoveSource => 'Usuń';

  @override
  String catalogResultsFor(String query) {
    return 'Wyniki dla „$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · dziś nie odpowiada';
  }

  @override
  String get catalogSearchHint => 'Szukaj w tym katalogu';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'W katalogu $source nic nie pasuje do „$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Szukaj';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source jest już na Twojej liście';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n z $total na tym ekranie',
      many: '$n z $total na tym ekranie',
      few: '$n z $total na tym ekranie',
      one: '$n z $total na tym ekranie',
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
      'wayIn': 'elementy w języku $language z $source w $wayIn',
      'crumb': '$crumb · tylko w języku $language, według katalogu',
      'search': '$source wyszukał „$query” wśród swoich $kind',
      'other': 'Jeden język, jeden typ pliku: tak mówi sam katalog.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · kolejność samego katalogu';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogi';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Strona główna – $source';
  }

  @override
  String get catalogTryAgain => 'Spróbuj ponownie';

  @override
  String catalogVisitWebsite(String source) {
    return 'Otwórz $source';
  }

  @override
  String get collectionActionEdit => 'Edytuj szczegóły';

  @override
  String get collectionFabOpenActions => 'Otwórz opcje dodawania';

  @override
  String get collectionFilterAll => 'Wszystkie';

  @override
  String get collectionOfflineMode => 'Tryb offline';

  @override
  String get collectionSearchHint => 'Szukaj';

  @override
  String get collectionSortTooltip => 'Sortuj';

  @override
  String get commonCancel => 'Anuluj';

  @override
  String get commonDownloadFailedRetry =>
      'Pobieranie nie powiodło się. Dotknij dwukrotnie, aby spróbować ponownie.';

  @override
  String get commonError => 'Błąd';

  @override
  String get commonGotIt => 'Rozumiem';

  @override
  String get commonLoading => 'Ładowanie...';

  @override
  String get commonRetry => 'Spróbuj ponownie';

  @override
  String get commonUnknown => 'Nieznany';

  @override
  String get guidanceNextStep => 'Dalej';

  @override
  String get guidancePreviousStep => 'Wstecz';

  @override
  String get guidanceSkip => 'Pomiń';

  @override
  String get helpFaq => 'Najczęstsze pytania';

  @override
  String get helpFaqNoResults => 'Nie znaleziono pasujących pytań.';

  @override
  String get helpFaqSearchHint => 'Szukaj pytań...';

  @override
  String get helpTitle => 'Pomoc';

  @override
  String get monetizationPaywallError =>
      'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get monetizationPaywallPurchaseButton => 'Odblokuj';

  @override
  String get monetizationPaywallRestoreButton => 'Przywróć zakup';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Witaj z powrotem. Wszystko znów jest odblokowane.';

  @override
  String get monetizationPaywallStoreRetry => 'Spróbuj ponownie';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Nie można załadować opcji zakupu. Spróbuj ponownie.';

  @override
  String get monetizationPaywallSubscribeButton => 'Subskrybuj';

  @override
  String get monetizationPaywallSubtitle => 'Jeden zakup, twój na zawsze';

  @override
  String get monetizationPaywallTitle => 'Odblokuj wszystko';

  @override
  String get monetizationRestoreNotFoundToast => 'Nie znaleziono zakupu';

  @override
  String get monetizationRestorePurchasesAction => 'Przywróć zakupy';

  @override
  String get monetizationRestoreSuccessToast => 'Zakup przywrócony';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Bezpłatnie';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Odblokowano';

  @override
  String get monetizationUnlockNudgeBody =>
      'Odblokuj wszystko jednorazowym zakupem.';

  @override
  String get monetizationUnlockNudgeCta => 'Odblokuj';

  @override
  String get monetizationUnlockNudgeDismiss => 'Nie teraz';

  @override
  String get monetizationUnlockNudgeTitle => 'Podobało ci się?';

  @override
  String get viewerCloseTooltip => 'Zamknij';

  @override
  String get viewerContentsTooltip => 'Spis treści';

  @override
  String get viewerNextSectionTooltip => 'Następna sekcja';

  @override
  String get viewerNextUnitTooltip => 'Następna strona';

  @override
  String get viewerPreviousSectionTooltip => 'Poprzednia sekcja';

  @override
  String get viewerPreviousUnitTooltip => 'Poprzednia strona';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Ustawienia';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Strona $current z $total';
  }
}
