// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class CarinaLocalizationsRo extends CarinaLocalizations {
  CarinaLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Adaugă oricum';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Deschide \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Acest element corespunde unuia deja existent în colecția ta.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Acest element este deja în colecția ta.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Acest element ar putea fi deja în colecția ta.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Deja în colecția ta';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platformă neacceptată';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Activează permisiunea de stocare în setări';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Permisiunea de stocare este necesară pentru a adăuga elemente';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Ceva a mers prost. Te rog încearcă din nou.';

  @override
  String get catalogAddSourceAction => 'Adaugă';

  @override
  String get catalogAddSourceHint => 'Adresă';

  @override
  String get catalogAddSourceTitle => 'Adaugă catalog';

  @override
  String get catalogAddSourceUnreachable => 'Această adresă nu a răspuns.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Limbă';

  @override
  String get catalogAxisSubject => 'Subiect';

  @override
  String get catalogBackToFrontPage => 'Înapoi la pagina principală';

  @override
  String get catalogCancelSearch => 'Anulează căutarea';

  @override
  String get catalogClearSearch => 'Șterge căutarea';

  @override
  String get catalogDropKind => 'Renunță la tip';

  @override
  String get catalogDropLanguage => 'Renunță la limbă';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source are $kind și are elemente în $language. Dar nimic care să fie amândouă.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Fără $kind în $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Verificați conexiunea și încercați din nou.';

  @override
  String catalogFailBusy(String source) {
    return '$source este ocupat acum.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source nu mai are $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source nu a deschis $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source cere o autentificare pe care această aplicație nu o poate oferi încă.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host a răspuns cu ceva ce această aplicație nu a putut citi.';
  }

  @override
  String get catalogFrontPage => 'pagina principală';

  @override
  String get catalogGroupEverythingElse => 'Tot restul';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de elemente pe acest ecran, după $axis',
      few: '$count elemente pe acest ecran, după $axis',
      one: '$count element pe acest ecran, după $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Nu este nimic în $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Mai multe din acest catalog';

  @override
  String get catalogMoreInformation => 'Mai multe informații';

  @override
  String get catalogNothingToAcquire =>
      'Niciun format de descărcare disponibil';

  @override
  String catalogNothingToShow(String source) {
    return '$source nu a publicat nimic de afișat.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source a publicat acest element doar în formatul $format, pe care această aplicație nu îl poate deschide.';
  }

  @override
  String get catalogOtherFormats => 'Alte formate';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Această aplicație restrânge elementele de pe acest ecran. Restul catalogului rămâne neschimbat.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source răspunde singur la asta, așa că se restrânge tot catalogul.';
  }

  @override
  String get catalogPillAnyKind => 'Orice';

  @override
  String get catalogPillAnyLanguage => 'Orice limbă';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tip · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Limbă · $language';
  }

  @override
  String get catalogRemoveSource => 'Elimină';

  @override
  String catalogResultsFor(String query) {
    return 'Rezultate pentru „$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · nu răspunde azi';
  }

  @override
  String get catalogSearchHint => 'Caută în acest catalog';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Nimic din $source nu corespunde cu „$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Caută';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source este deja în lista ta';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n din $total pe acest ecran',
      few: '$n din $total pe acest ecran',
      one: '$n din $total pe acest ecran',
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
      'wayIn': 'elemente în $language de la $source în $wayIn',
      'crumb': '$crumb · doar în $language, potrivit catalogului',
      'search': '$source a căutat „$query” printre $kind sale',
      'other': 'O limbă, un tip de fișier: o spune chiar catalogul.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · ordinea catalogului însuși';
  }

  @override
  String get catalogSwitcherTitle => 'Cataloage';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Pagina principală – $source';
  }

  @override
  String get catalogTryAgain => 'Încearcă din nou';

  @override
  String catalogVisitWebsite(String source) {
    return 'Vizitează $source';
  }

  @override
  String get collectionActionEdit => 'Editează detalii';

  @override
  String get collectionFabOpenActions => 'Deschide opțiunile de adăugare';

  @override
  String get collectionFilterAll => 'Toate';

  @override
  String get collectionOfflineMode => 'Mod offline';

  @override
  String get collectionSearchHint => 'Caută';

  @override
  String get collectionSortTooltip => 'Sortare';

  @override
  String get commonCancel => 'Anulează';

  @override
  String get commonDownloadFailedRetry =>
      'Descărcarea a eșuat. Atinge de două ori pentru a reîncerca.';

  @override
  String get commonError => 'Eroare';

  @override
  String get commonGotIt => 'Am înțeles';

  @override
  String get commonLoading => 'Se încarcă...';

  @override
  String get commonRetry => 'Reîncearcă';

  @override
  String get commonUnknown => 'Necunoscut';

  @override
  String get guidanceNextStep => 'Înainte';

  @override
  String get guidancePreviousStep => 'Înapoi';

  @override
  String get guidanceSkip => 'Omite';

  @override
  String get helpFaq => 'Întrebări frecvente';

  @override
  String get helpFaqNoResults => 'Nu s-au găsit întrebări potrivite.';

  @override
  String get helpFaqSearchHint => 'Caută întrebări...';

  @override
  String get helpTitle => 'Ajutor';

  @override
  String get monetizationPaywallError =>
      'Ceva a mers prost. Te rog încearcă din nou.';

  @override
  String get monetizationPaywallPurchaseButton => 'Deblochează';

  @override
  String get monetizationPaywallRestoreButton => 'Restaurează achiziția';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Bun revenit. Totul este deblocat din nou.';

  @override
  String get monetizationPaywallStoreRetry => 'Încearcă din nou';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Opțiunile de cumpărare nu au putut fi încărcate. Vă rugăm încercați din nou.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonează-te';

  @override
  String get monetizationPaywallSubtitle =>
      'O singură achiziție, a ta pentru totdeauna';

  @override
  String get monetizationPaywallTitle => 'Deblochează tot';

  @override
  String get monetizationRestoreNotFoundToast => 'Nu s-a găsit nicio achiziție';

  @override
  String get monetizationRestorePurchasesAction => 'Restaurează achizițiile';

  @override
  String get monetizationRestoreSuccessToast => 'Achiziție restaurată';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuit';

  @override
  String get monetizationStatusLabel => 'Stare';

  @override
  String get monetizationStatusUnlocked => 'Deblocat';

  @override
  String get monetizationUnlockNudgeBody =>
      'Deblochează tot cu o achiziție unică.';

  @override
  String get monetizationUnlockNudgeCta => 'Deblochează';

  @override
  String get monetizationUnlockNudgeDismiss => 'Nu acum';

  @override
  String get monetizationUnlockNudgeTitle => 'Ți-a plăcut?';

  @override
  String get viewerCloseTooltip => 'Închide';

  @override
  String get viewerContentsTooltip => 'Cuprins';

  @override
  String get viewerNextSectionTooltip => 'Secțiunea următoare';

  @override
  String get viewerNextUnitTooltip => 'Pagina următoare';

  @override
  String get viewerPreviousSectionTooltip => 'Secțiunea anterioară';

  @override
  String get viewerPreviousUnitTooltip => 'Pagina anterioară';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Setări';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Pagina $current din $total';
  }
}
