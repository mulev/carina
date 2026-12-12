// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class CarinaLocalizationsEn extends CarinaLocalizations {
  CarinaLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Add anyway';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Open \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'This item matches one already in your collection.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'This item is already in your collection.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'This item may already be in your collection.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Already in your collection';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platform not supported';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Please enable storage permission in settings';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Storage permission is required to add items';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Something went wrong. Please try again.';

  @override
  String get catalogAddSourceAction => 'Add';

  @override
  String get catalogAddSourceHint => 'Address';

  @override
  String get catalogAddSourceTitle => 'Add Catalog';

  @override
  String get catalogAddSourceUnreachable => 'That address did not answer.';

  @override
  String get catalogAxisAuthor => 'Author';

  @override
  String get catalogAxisLanguage => 'Language';

  @override
  String get catalogAxisSubject => 'Subject';

  @override
  String get catalogBackToFrontPage => 'Back to the front page';

  @override
  String get catalogCancelSearch => 'Cancel search';

  @override
  String get catalogClearSearch => 'Clear Search';

  @override
  String get catalogDropKind => 'Drop the kind';

  @override
  String get catalogDropLanguage => 'Drop the language';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source has $kind, and it has $language items. It has none that are both.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'No $kind in $language';
  }

  @override
  String get catalogErrorNetwork => 'Check your connection and try again.';

  @override
  String catalogFailBusy(String source) {
    return '$source is busy right now.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source no longer has $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source would not open $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source asks for a sign-in this app cannot give yet.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host answered with something this app could not read.';
  }

  @override
  String get catalogFrontPage => 'the front page';

  @override
  String get catalogGroupEverythingElse => 'Everything else';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count items on this screen, by $axis',
      one: 'The item on this screen, by $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb is empty.';
  }

  @override
  String get catalogMoreFromSource => 'More from this catalog';

  @override
  String get catalogMoreInformation => 'More information';

  @override
  String get catalogNothingToAcquire => 'No download formats available';

  @override
  String catalogNothingToShow(String source) {
    return '$source published nothing to show.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source published this only as $format, which this app cannot open.';
  }

  @override
  String get catalogOtherFormats => 'Other formats';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'This app narrows the items on this screen. The rest of the catalog is unchanged.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source answers this itself, so the whole catalog is narrowed.';
  }

  @override
  String get catalogPillAnyKind => 'Anything';

  @override
  String get catalogPillAnyLanguage => 'Any language';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Kind · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Language · $language';
  }

  @override
  String get catalogRemoveSource => 'Remove';

  @override
  String catalogResultsFor(String query) {
    return 'Results for “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · not answering today';
  }

  @override
  String get catalogSearchHint => 'Search this catalog';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Nothing in $source matches “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Search';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source is already in your list';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n of the $total on this screen',
      one: '$n of the $total on this screen',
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
      'wayIn': '$source\'s $language items in $wayIn',
      'crumb': '$crumb · $language only, from the catalog',
      'search': '$source searched its $kind for “$query”',
      'other': 'One language, one kind: this catalog says so itself.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · the catalog\'s own order';
  }

  @override
  String get catalogSwitcherTitle => 'Catalogs';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source front page';
  }

  @override
  String get catalogTryAgain => 'Try again';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visit $source';
  }

  @override
  String get collectionActionEdit => 'Edit Details';

  @override
  String get collectionFabOpenActions => 'Open add options';

  @override
  String get collectionFilterAll => 'All';

  @override
  String get collectionOfflineMode => 'Offline mode';

  @override
  String get collectionSearchHint => 'Search';

  @override
  String get collectionSortTooltip => 'Sort';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDownloadFailedRetry =>
      'Download failed. Double tap to retry.';

  @override
  String get commonError => 'Error';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get guidanceNextStep => 'Next';

  @override
  String get guidancePreviousStep => 'Back';

  @override
  String get guidanceSkip => 'Skip';

  @override
  String get helpFaq => 'FAQ';

  @override
  String get helpFaqNoResults => 'No matching questions found.';

  @override
  String get helpFaqSearchHint => 'Search questions...';

  @override
  String get helpTitle => 'Help';

  @override
  String get monetizationPaywallError =>
      'Something went wrong. Please try again.';

  @override
  String get monetizationPaywallPurchaseButton => 'Unlock';

  @override
  String get monetizationPaywallRestoreButton => 'Restore purchase';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Welcome back. Everything is unlocked again.';

  @override
  String get monetizationPaywallStoreRetry => 'Try again';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Unable to load purchase options. Please try again.';

  @override
  String get monetizationPaywallSubscribeButton => 'Subscribe';

  @override
  String get monetizationPaywallSubtitle => 'One purchase, yours for good';

  @override
  String get monetizationPaywallTitle => 'Unlock everything';

  @override
  String get monetizationRestoreNotFoundToast => 'No purchase found';

  @override
  String get monetizationRestorePurchasesAction => 'Restore purchases';

  @override
  String get monetizationRestoreSuccessToast => 'Purchase restored';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Free';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Unlocked';

  @override
  String get monetizationUnlockNudgeBody =>
      'Unlock everything with a one-time purchase.';

  @override
  String get monetizationUnlockNudgeCta => 'Unlock';

  @override
  String get monetizationUnlockNudgeDismiss => 'Not now';

  @override
  String get monetizationUnlockNudgeTitle => 'Enjoyed that?';

  @override
  String get viewerCloseTooltip => 'Close';

  @override
  String get viewerContentsTooltip => 'Contents';

  @override
  String get viewerNextSectionTooltip => 'Next section';

  @override
  String get viewerNextUnitTooltip => 'Next page';

  @override
  String get viewerPreviousSectionTooltip => 'Previous section';

  @override
  String get viewerPreviousUnitTooltip => 'Previous page';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Settings';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Page $current of $total';
  }
}
