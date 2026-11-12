// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Modern Greek (`el`).
class CarinaLocalizationsEl extends CarinaLocalizations {
  CarinaLocalizationsEl([String locale = 'el']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Προσθήκη ούτως ή άλλως';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Άνοιγμα \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Αυτό το στοιχείο ταιριάζει με ένα που υπάρχει ήδη στη συλλογή σου.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Αυτό το στοιχείο βρίσκεται ήδη στη συλλογή σου.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Αυτό το στοιχείο ίσως βρίσκεται ήδη στη συλλογή σου.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Ήδη στη συλλογή σου';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Η πλατφόρμα δεν υποστηρίζεται';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Ενεργοποιήστε την άδεια αποθήκευσης στις ρυθμίσεις';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Απαιτείται άδεια αποθήκευσης για την προσθήκη στοιχείων';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Κάτι πήγε στραβά. Παρακαλώ δοκιμάστε ξανά.';

  @override
  String get catalogAddSourceAction => 'Προσθήκη';

  @override
  String get catalogAddSourceHint => 'Διεύθυνση';

  @override
  String get catalogAddSourceTitle => 'Προσθήκη καταλόγου';

  @override
  String get catalogAddSourceUnreachable => 'Αυτή η διεύθυνση δεν απάντησε.';

  @override
  String get catalogAxisAuthor => 'Συγγραφέας';

  @override
  String get catalogAxisLanguage => 'Γλώσσα';

  @override
  String get catalogAxisSubject => 'Θέμα';

  @override
  String get catalogBackToFrontPage => 'Πίσω στην αρχική σελίδα';

  @override
  String get catalogCancelSearch => 'Ακύρωση αναζήτησης';

  @override
  String get catalogClearSearch => 'Καθαρισμός αναζήτησης';

  @override
  String get catalogDropKind => 'Κατάργηση είδους';

  @override
  String get catalogDropLanguage => 'Κατάργηση γλώσσας';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'Το $source έχει $kind και έχει στοιχεία στα $language. Αλλά τίποτα που να είναι και τα δύο.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Δεν υπάρχουν $kind στα $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Ελέγξτε τη σύνδεσή σας και δοκιμάστε ξανά.';

  @override
  String catalogFailBusy(String source) {
    return '$source: απασχολημένο αυτή τη στιγμή.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source: δεν έχει πια $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source: δεν άνοιξε $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source: ζητά σύνδεση που αυτή η εφαρμογή δεν μπορεί ακόμη να δώσει.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host: απάντησε με κάτι που αυτή η εφαρμογή δεν μπόρεσε να διαβάσει.';
  }

  @override
  String get catalogFrontPage => 'την αρχική σελίδα';

  @override
  String get catalogGroupEverythingElse => 'Όλα τα υπόλοιπα';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count στοιχεία σε αυτήν την οθόνη. Ομαδοποίηση: $axis',
      one: '$count στοιχείο σε αυτήν την οθόνη. Ομαδοποίηση: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Δεν υπάρχει τίποτα στο $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Περισσότερα από αυτόν τον κατάλογο';

  @override
  String get catalogMoreInformation => 'Περισσότερες πληροφορίες';

  @override
  String get catalogNothingToAcquire => 'Δεν υπάρχουν διαθέσιμες μορφές λήψης';

  @override
  String catalogNothingToShow(String source) {
    return 'Ο $source δεν δημοσίευσε τίποτα για εμφάνιση.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return 'Ο $source το δημοσίευσε μόνο σε μορφή $format, την οποία αυτή η εφαρμογή δεν μπορεί να ανοίξει.';
  }

  @override
  String get catalogOtherFormats => 'Άλλες μορφές';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Αυτή η εφαρμογή περιορίζει τα στοιχεία αυτής της οθόνης. Ο υπόλοιπος κατάλογος μένει ίδιος.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return 'Το $source απαντά μόνο του, οπότε περιορίζεται ολόκληρος ο κατάλογος.';
  }

  @override
  String get catalogPillAnyKind => 'Οτιδήποτε';

  @override
  String get catalogPillAnyLanguage => 'Όλες οι γλώσσες';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Είδος · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Γλώσσα · $language';
  }

  @override
  String get catalogRemoveSource => 'Αφαίρεση';

  @override
  String catalogResultsFor(String query) {
    return 'Αποτελέσματα για «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · δεν απαντά σήμερα';
  }

  @override
  String get catalogSearchHint => 'Αναζήτηση σε αυτόν τον κατάλογο';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Τίποτα στον $source δεν ταιριάζει με «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Αναζήτηση';

  @override
  String catalogSourceAlreadySaved(String source) {
    return 'Το $source υπάρχει ήδη στη λίστα σας';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n από τα $total σε αυτήν την οθόνη',
      one: '$n από τα $total σε αυτήν την οθόνη',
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
      'wayIn': 'στοιχεία στα $language από $source στο $wayIn',
      'crumb': '$crumb · μόνο στα $language, σύμφωνα με τον κατάλογο',
      'search': 'Ο $source αναζήτησε «$query» στα $kind του',
      'other': 'Μία γλώσσα, ένας τύπος αρχείου: το λέει ο ίδιος ο κατάλογος.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · η σειρά του ίδιου του καταλόγου';
  }

  @override
  String get catalogSwitcherTitle => 'Κατάλογοι';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Αρχική σελίδα του $source';
  }

  @override
  String get catalogTryAgain => 'Δοκιμάστε ξανά';

  @override
  String catalogVisitWebsite(String source) {
    return 'Επίσκεψη στο $source';
  }

  @override
  String get collectionActionEdit => 'Επεξεργασία λεπτομερειών';

  @override
  String get collectionFabOpenActions => 'Άνοιγμα επιλογών προσθήκης';

  @override
  String get collectionFilterAll => 'Όλα';

  @override
  String get collectionOfflineMode => 'Εκτός σύνδεσης';

  @override
  String get collectionSearchHint => 'Αναζήτηση';

  @override
  String get collectionSortTooltip => 'Ταξινόμηση';

  @override
  String get commonCancel => 'Ακύρωση';

  @override
  String get commonDownloadFailedRetry =>
      'Η λήψη απέτυχε. Πατήστε δύο φορές για επανάληψη.';

  @override
  String get commonError => 'Σφάλμα';

  @override
  String get commonGotIt => 'Εντάξει';

  @override
  String get commonLoading => 'Φόρτωση...';

  @override
  String get commonRetry => 'Επανάληψη';

  @override
  String get commonUnknown => 'Άγνωστο';

  @override
  String get guidanceNextStep => 'Επόμενο';

  @override
  String get guidancePreviousStep => 'Πίσω';

  @override
  String get guidanceSkip => 'Παράλειψη';

  @override
  String get helpFaq => 'Συχνές ερωτήσεις';

  @override
  String get helpFaqNoResults => 'Δεν βρέθηκαν σχετικές ερωτήσεις.';

  @override
  String get helpFaqSearchHint => 'Αναζήτηση ερωτήσεων...';

  @override
  String get helpTitle => 'Βοήθεια';

  @override
  String get monetizationPaywallError =>
      'Κάτι πήγε στραβά. Παρακαλώ δοκιμάστε ξανά.';

  @override
  String get monetizationPaywallPurchaseButton => 'Ξεκλείδωμα';

  @override
  String get monetizationPaywallRestoreButton => 'Επαναφορά αγοράς';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Καλώς ήρθες ξανά. Όλα ξεκλειδώθηκαν πάλι.';

  @override
  String get monetizationPaywallStoreRetry => 'Δοκιμάστε ξανά';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Δεν ήταν δυνατή η φόρτωση επιλογών αγοράς. Παρακαλώ δοκιμάστε ξανά.';

  @override
  String get monetizationPaywallSubscribeButton => 'Συνδρομή';

  @override
  String get monetizationPaywallSubtitle => 'Μία αγορά, δική σου για πάντα';

  @override
  String get monetizationPaywallTitle => 'Ξεκλείδωσε τα πάντα';

  @override
  String get monetizationRestoreNotFoundToast => 'Δεν βρέθηκε αγορά';

  @override
  String get monetizationRestorePurchasesAction => 'Επαναφορά αγορών';

  @override
  String get monetizationRestoreSuccessToast => 'Η αγορά επαναφέρθηκε';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Δωρεάν';

  @override
  String get monetizationStatusLabel => 'Κατάσταση';

  @override
  String get monetizationStatusUnlocked => 'Ξεκλειδωμένο';

  @override
  String get monetizationUnlockNudgeBody =>
      'Ξεκλείδωσε τα πάντα με μία εφάπαξ αγορά.';

  @override
  String get monetizationUnlockNudgeCta => 'Ξεκλείδωμα';

  @override
  String get monetizationUnlockNudgeDismiss => 'Όχι τώρα';

  @override
  String get monetizationUnlockNudgeTitle => 'Σου άρεσε;';

  @override
  String get viewerCloseTooltip => 'Κλείσιμο';

  @override
  String get viewerContentsTooltip => 'Περιεχόμενα';

  @override
  String get viewerNextSectionTooltip => 'Επόμενη ενότητα';

  @override
  String get viewerNextUnitTooltip => 'Επόμενη σελίδα';

  @override
  String get viewerPreviousSectionTooltip => 'Προηγούμενη ενότητα';

  @override
  String get viewerPreviousUnitTooltip => 'Προηγούμενη σελίδα';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Ρυθμίσεις';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Σελίδα $current από $total';
  }
}
