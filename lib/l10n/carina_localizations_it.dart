// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class CarinaLocalizationsIt extends CarinaLocalizations {
  CarinaLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Aggiungi comunque';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Apri \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Questo elemento corrisponde a uno già presente nella tua collezione.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Questo elemento è già nella tua collezione.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Questo elemento potrebbe essere già nella tua collezione.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Già nella tua collezione';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Piattaforma non supportata';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Abilita l\'autorizzazione all\'archiviazione nelle impostazioni';

  @override
  String get acquisitionPermissionStorageRequired =>
      'È necessaria l\'autorizzazione all\'archiviazione per aggiungere elementi';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Qualcosa è andato storto. Riprova.';

  @override
  String get catalogAddSourceAction => 'Aggiungi';

  @override
  String get catalogAddSourceHint => 'Indirizzo';

  @override
  String get catalogAddSourceTitle => 'Aggiungi catalogo';

  @override
  String get catalogAddSourceUnreachable => 'Questo indirizzo non ha risposto.';

  @override
  String get catalogAxisAuthor => 'Autore';

  @override
  String get catalogAxisLanguage => 'Lingua';

  @override
  String get catalogAxisSubject => 'Argomento';

  @override
  String get catalogBackToFrontPage => 'Torna alla pagina iniziale';

  @override
  String get catalogCancelSearch => 'Annulla ricerca';

  @override
  String get catalogClearSearch => 'Svuota ricerca';

  @override
  String get catalogDropKind => 'Togli il tipo';

  @override
  String get catalogDropLanguage => 'Togli la lingua';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source ha $kind e ha elementi in $language. Ma niente che sia entrambe le cose.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Niente $kind in $language';
  }

  @override
  String get catalogErrorNetwork => 'Controlla la connessione e riprova.';

  @override
  String catalogFailBusy(String source) {
    return '$source è occupato in questo momento.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source non ha più $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source non ha aperto $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source chiede un accesso che questa app non può ancora fornire.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host ha risposto con qualcosa che questa app non è riuscita a leggere.';
  }

  @override
  String get catalogFrontPage => 'la pagina iniziale';

  @override
  String get catalogGroupEverythingElse => 'Tutto il resto';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi in questa schermata, per $axis',
      one: '$count elemento in questa schermata, per $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Non c\'è nulla in $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Altro da questo catalogo';

  @override
  String get catalogMoreInformation => 'Altre informazioni';

  @override
  String get catalogNothingToAcquire =>
      'Nessun formato di download disponibile';

  @override
  String catalogNothingToShow(String source) {
    return '$source non ha pubblicato nulla da mostrare.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source pubblica questo solo in formato $format, che questa app non può aprire.';
  }

  @override
  String get catalogOtherFormats => 'Altri formati';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Questa app filtra gli elementi di questa schermata. Il resto del catalogo non cambia.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source risponde da sé, quindi viene filtrato l\'intero catalogo.';
  }

  @override
  String get catalogPillAnyKind => 'Qualsiasi cosa';

  @override
  String get catalogPillAnyLanguage => 'Tutte le lingue';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tipo · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Lingua · $language';
  }

  @override
  String get catalogRemoveSource => 'Rimuovi';

  @override
  String catalogResultsFor(String query) {
    return 'Risultati per «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · oggi non risponde';
  }

  @override
  String get catalogSearchHint => 'Cerca in questo catalogo';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'In $source non c\'è nulla che corrisponda a «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Cerca';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source è già nella tua lista';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n di $total in questa schermata',
      one: '$n di $total in questa schermata',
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
      'wayIn': 'elementi in $language di $source in $wayIn',
      'crumb': '$crumb · solo in $language, secondo il catalogo',
      'search': '$source ha cercato «$query» tra i suoi $kind',
      'other': 'Una lingua, un tipo di file: lo dice il catalogo stesso.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · l\'ordine del catalogo stesso';
  }

  @override
  String get catalogSwitcherTitle => 'Cataloghi';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Pagina iniziale di $source';
  }

  @override
  String get catalogTryAgain => 'Riprova';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visita $source';
  }

  @override
  String get collectionActionEdit => 'Modifica dettagli';

  @override
  String get collectionFabOpenActions => 'Apri opzioni di aggiunta';

  @override
  String get collectionFilterAll => 'Tutto';

  @override
  String get collectionOfflineMode => 'Modalità offline';

  @override
  String get collectionSearchHint => 'Cerca';

  @override
  String get collectionSortTooltip => 'Ordina';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonDownloadFailedRetry =>
      'Download non riuscito. Tocca due volte per riprovare.';

  @override
  String get commonError => 'Errore';

  @override
  String get commonGotIt => 'Ho capito';

  @override
  String get commonLoading => 'Caricamento...';

  @override
  String get commonRetry => 'Riprova';

  @override
  String get commonUnknown => 'Sconosciuto';

  @override
  String get guidanceNextStep => 'Avanti';

  @override
  String get guidancePreviousStep => 'Indietro';

  @override
  String get guidanceSkip => 'Salta';

  @override
  String get helpFaq => 'Domande frequenti';

  @override
  String get helpFaqNoResults => 'Nessuna domanda corrispondente trovata.';

  @override
  String get helpFaqSearchHint => 'Cerca domande...';

  @override
  String get helpTitle => 'Aiuto';

  @override
  String get monetizationPaywallError => 'Qualcosa è andato storto. Riprova.';

  @override
  String get monetizationPaywallPurchaseButton => 'Sblocca';

  @override
  String get monetizationPaywallRestoreButton => 'Ripristina acquisto';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Bentornato. Tutto è di nuovo sbloccato.';

  @override
  String get monetizationPaywallStoreRetry => 'Riprova';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Impossibile caricare le opzioni di acquisto. Riprova.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abbonati';

  @override
  String get monetizationPaywallSubtitle => 'Un acquisto, tuo per sempre';

  @override
  String get monetizationPaywallTitle => 'Sblocca tutto';

  @override
  String get monetizationRestoreNotFoundToast => 'Nessun acquisto trovato';

  @override
  String get monetizationRestorePurchasesAction => 'Ripristina acquisti';

  @override
  String get monetizationRestoreSuccessToast => 'Acquisto ripristinato';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuito';

  @override
  String get monetizationStatusLabel => 'Stato';

  @override
  String get monetizationStatusUnlocked => 'Sbloccato';

  @override
  String get monetizationUnlockNudgeBody =>
      'Sblocca tutto con un acquisto unico.';

  @override
  String get monetizationUnlockNudgeCta => 'Sblocca';

  @override
  String get monetizationUnlockNudgeDismiss => 'Non ora';

  @override
  String get monetizationUnlockNudgeTitle => 'Ti è piaciuto?';

  @override
  String get viewerCloseTooltip => 'Chiudi';

  @override
  String get viewerContentsTooltip => 'Sommario';

  @override
  String get viewerNextSectionTooltip => 'Sezione successiva';

  @override
  String get viewerNextUnitTooltip => 'Pagina successiva';

  @override
  String get viewerPreviousSectionTooltip => 'Sezione precedente';

  @override
  String get viewerPreviousUnitTooltip => 'Pagina precedente';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Impostazioni';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Pagina $current di $total';
  }
}
