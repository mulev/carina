// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class CarinaLocalizationsFr extends CarinaLocalizations {
  CarinaLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Ajouter quand même';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Ouvrir \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Cet élément correspond à un élément déjà présent dans votre collection.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Cet élément est déjà dans votre collection.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Cet élément est peut-être déjà dans votre collection.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Déjà dans votre collection';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plateforme non prise en charge';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Veuillez activer l’autorisation de stockage dans les paramètres';

  @override
  String get acquisitionPermissionStorageRequired =>
      'L’autorisation de stockage est requise pour ajouter des éléments';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Une erreur s\'est produite. Veuillez réessayer.';

  @override
  String get catalogAddSourceAction => 'Ajouter';

  @override
  String get catalogAddSourceHint => 'Adresse';

  @override
  String get catalogAddSourceTitle => 'Ajouter un catalogue';

  @override
  String get catalogAddSourceUnreachable => 'Cette adresse n’a pas répondu.';

  @override
  String get catalogAxisAuthor => 'Auteur';

  @override
  String get catalogAxisLanguage => 'Langue';

  @override
  String get catalogAxisSubject => 'Sujet';

  @override
  String get catalogBackToFrontPage => 'Retour à la page d\'accueil';

  @override
  String get catalogCancelSearch => 'Annuler la recherche';

  @override
  String get catalogClearSearch => 'Effacer la recherche';

  @override
  String get catalogDropKind => 'Retirer le type';

  @override
  String get catalogDropLanguage => 'Retirer la langue';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source a $kind, et a des éléments en $language. Mais rien qui soit les deux à la fois.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Pas de $kind en $language';
  }

  @override
  String get catalogErrorNetwork => 'Vérifiez votre connexion et réessayez.';

  @override
  String catalogFailBusy(String source) {
    return '$source est très sollicité en ce moment.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source n\'a plus $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source n\'a pas ouvert $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source demande une connexion que cette application ne peut pas encore fournir.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host a répondu quelque chose que cette application n\'a pas pu lire.';
  }

  @override
  String get catalogFrontPage => 'la page d\'accueil';

  @override
  String get catalogGroupEverythingElse => 'Tout le reste';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments sur cet écran, par $axis',
      one: '$count élément sur cet écran, par $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Il n\'y a rien dans $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Plus dans ce catalogue';

  @override
  String get catalogMoreInformation => 'Plus d\'informations';

  @override
  String get catalogNothingToAcquire =>
      'Aucun format de téléchargement disponible';

  @override
  String catalogNothingToShow(String source) {
    return '$source n\'a rien publié à afficher.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source ne publie ceci qu\'au format $format, que cette application ne peut pas ouvrir.';
  }

  @override
  String get catalogOtherFormats => 'Autres formats';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Cette application filtre les éléments de cet écran. Le reste du catalogue ne change pas.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source y répond lui-même : c\'est tout le catalogue qui est filtré.';
  }

  @override
  String get catalogPillAnyKind => 'Tout';

  @override
  String get catalogPillAnyLanguage => 'Toutes les langues';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Type · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Langue · $language';
  }

  @override
  String get catalogRemoveSource => 'Retirer';

  @override
  String catalogResultsFor(String query) {
    return 'Résultats pour « $query »';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · ne répond pas aujourd’hui';
  }

  @override
  String get catalogSearchHint => 'Rechercher dans ce catalogue';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Rien dans $source ne correspond à « $query ».';
  }

  @override
  String get catalogSearchTooltip => 'Rechercher';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source est déjà dans votre liste';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sur $total à l\'écran',
      one: '$n sur $total à l\'écran',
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
      'wayIn': 'éléments en $language de $source dans $wayIn',
      'crumb': '$crumb · uniquement en $language, d\'après le catalogue',
      'search': '$source a cherché « $query » dans ses $kind',
      'other': 'Une langue, un type de fichier : le catalogue le dit lui-même.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · l\'ordre du catalogue lui-même';
  }

  @override
  String get catalogSwitcherTitle => 'Catalogues';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Page d\'accueil de $source';
  }

  @override
  String get catalogTryAgain => 'Réessayer';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visiter $source';
  }

  @override
  String get collectionActionEdit => 'Modifier les détails';

  @override
  String get collectionFabOpenActions => 'Ouvrir les options d’ajout';

  @override
  String get collectionFilterAll => 'Tout';

  @override
  String get collectionOfflineMode => 'Mode hors ligne';

  @override
  String get collectionSearchHint => 'Rechercher';

  @override
  String get collectionSortTooltip => 'Trier';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonDownloadFailedRetry =>
      'Échec du téléchargement. Touchez deux fois pour réessayer.';

  @override
  String get commonError => 'Erreur';

  @override
  String get commonGotIt => 'Compris';

  @override
  String get commonLoading => 'Chargement...';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonUnknown => 'Inconnu';

  @override
  String get guidanceNextStep => 'Suivant';

  @override
  String get guidancePreviousStep => 'Retour';

  @override
  String get guidanceSkip => 'Passer';

  @override
  String get helpFaq => 'FAQ';

  @override
  String get helpFaqNoResults => 'Aucune question correspondante trouvée.';

  @override
  String get helpFaqSearchHint => 'Rechercher des questions...';

  @override
  String get helpTitle => 'Aide';

  @override
  String get monetizationPaywallError =>
      'Une erreur s\'est produite. Veuillez réessayer.';

  @override
  String get monetizationPaywallPurchaseButton => 'Débloquer';

  @override
  String get monetizationPaywallRestoreButton => 'Restaurer l\'achat';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Bon retour. Tout est de nouveau débloqué.';

  @override
  String get monetizationPaywallStoreRetry => 'Réessayer';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Impossible de charger les options d\'achat. Veuillez réessayer.';

  @override
  String get monetizationPaywallSubscribeButton => 'S\'abonner';

  @override
  String get monetizationPaywallSubtitle => 'Un achat, à vous pour toujours';

  @override
  String get monetizationPaywallTitle => 'Tout débloquer';

  @override
  String get monetizationRestoreNotFoundToast => 'Aucun achat trouvé';

  @override
  String get monetizationRestorePurchasesAction => 'Restaurer les achats';

  @override
  String get monetizationRestoreSuccessToast => 'Achat restauré';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuit';

  @override
  String get monetizationStatusLabel => 'Statut';

  @override
  String get monetizationStatusUnlocked => 'Déverrouillé';

  @override
  String get monetizationUnlockNudgeBody =>
      'Débloquez tout avec un achat unique.';

  @override
  String get monetizationUnlockNudgeCta => 'Débloquer';

  @override
  String get monetizationUnlockNudgeDismiss => 'Pas maintenant';

  @override
  String get monetizationUnlockNudgeTitle => 'Tu as aimé ?';

  @override
  String get viewerCloseTooltip => 'Fermer';

  @override
  String get viewerContentsTooltip => 'Sommaire';

  @override
  String get viewerNextSectionTooltip => 'Section suivante';

  @override
  String get viewerNextUnitTooltip => 'Page suivante';

  @override
  String get viewerPreviousSectionTooltip => 'Section précédente';

  @override
  String get viewerPreviousUnitTooltip => 'Page précédente';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Paramètres';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Page $current sur $total';
  }
}
