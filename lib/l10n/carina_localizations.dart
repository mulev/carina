// coverage:ignore-file

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'carina_localizations_ar.dart';
import 'carina_localizations_be.dart';
import 'carina_localizations_bg.dart';
import 'carina_localizations_bs.dart';
import 'carina_localizations_ca.dart';
import 'carina_localizations_cs.dart';
import 'carina_localizations_cy.dart';
import 'carina_localizations_da.dart';
import 'carina_localizations_de.dart';
import 'carina_localizations_el.dart';
import 'carina_localizations_en.dart';
import 'carina_localizations_es.dart';
import 'carina_localizations_et.dart';
import 'carina_localizations_eu.dart';
import 'carina_localizations_fi.dart';
import 'carina_localizations_fr.dart';
import 'carina_localizations_ga.dart';
import 'carina_localizations_gl.dart';
import 'carina_localizations_he.dart';
import 'carina_localizations_hi.dart';
import 'carina_localizations_hr.dart';
import 'carina_localizations_hu.dart';
import 'carina_localizations_id.dart';
import 'carina_localizations_is.dart';
import 'carina_localizations_it.dart';
import 'carina_localizations_ja.dart';
import 'carina_localizations_ko.dart';
import 'carina_localizations_lb.dart';
import 'carina_localizations_lt.dart';
import 'carina_localizations_lv.dart';
import 'carina_localizations_mk.dart';
import 'carina_localizations_mt.dart';
import 'carina_localizations_nb.dart';
import 'carina_localizations_nl.dart';
import 'carina_localizations_pl.dart';
import 'carina_localizations_pt.dart';
import 'carina_localizations_ro.dart';
import 'carina_localizations_ru.dart';
import 'carina_localizations_sk.dart';
import 'carina_localizations_sl.dart';
import 'carina_localizations_sq.dart';
import 'carina_localizations_sr.dart';
import 'carina_localizations_sv.dart';
import 'carina_localizations_th.dart';
import 'carina_localizations_tr.dart';
import 'carina_localizations_uk.dart';
import 'carina_localizations_ur.dart';
import 'carina_localizations_vi.dart';
import 'carina_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of CarinaLocalizations
/// returned by `CarinaLocalizations.of(context)`.
///
/// Applications need to include `CarinaLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/carina_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: CarinaLocalizations.localizationsDelegates,
///   supportedLocales: CarinaLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the CarinaLocalizations.supportedLocales
/// property.
abstract class CarinaLocalizations {
  CarinaLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static CarinaLocalizations? of(BuildContext context) {
    return Localizations.of<CarinaLocalizations>(context, CarinaLocalizations);
  }

  static const LocalizationsDelegate<CarinaLocalizations> delegate =
      _CarinaLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('be'),
    Locale('bg'),
    Locale('bs'),
    Locale('ca'),
    Locale('cs'),
    Locale('cy'),
    Locale('da'),
    Locale('de'),
    Locale('el'),
    Locale('en'),
    Locale('es'),
    Locale('et'),
    Locale('eu'),
    Locale('fi'),
    Locale('fr'),
    Locale('ga'),
    Locale('gl'),
    Locale('he'),
    Locale('hi'),
    Locale('hr'),
    Locale('hu'),
    Locale('id'),
    Locale('is'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('lb'),
    Locale('lt'),
    Locale('lv'),
    Locale('mk'),
    Locale('mt'),
    Locale('nb'),
    Locale('nl'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('ro'),
    Locale('ru'),
    Locale('sk'),
    Locale('sl'),
    Locale('sq'),
    Locale('sr'),
    Locale('sv'),
    Locale('th'),
    Locale('tr'),
    Locale('uk'),
    Locale('ur'),
    Locale('vi'),
    Locale('zh'),
    Locale('zh', 'TW'),
  ];

  /// Label of the duplicate sheet's secondary action, which adds the incoming item even though a match exists
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get acquisitionDuplicateAddAnyway;

  /// Label of the duplicate sheet's primary action, which opens the item already in the collection
  ///
  /// In en, this message translates to:
  /// **'Open \"{title}\"'**
  String acquisitionDuplicateOpen(String title);

  /// Body of the duplicate sheet when a hash or identifier match makes the duplicate certain
  ///
  /// In en, this message translates to:
  /// **'This item matches one already in your collection.'**
  String get acquisitionDuplicateSheetBody;

  /// Body of the duplicate sheet when the title similarity scored above the high-confidence threshold
  ///
  /// In en, this message translates to:
  /// **'This item is already in your collection.'**
  String get acquisitionDuplicateSheetBodyHighConfidence;

  /// Body of the duplicate sheet when the title similarity scored below the high-confidence threshold
  ///
  /// In en, this message translates to:
  /// **'This item may already be in your collection.'**
  String get acquisitionDuplicateSheetBodyLowConfidence;

  /// Title of the sheet shown when an incoming item matches one the collection already holds
  ///
  /// In en, this message translates to:
  /// **'Already in your collection'**
  String get acquisitionDuplicateSheetTitle;

  /// Shown when a storage permission is requested on a platform carina has no permission flow for
  ///
  /// In en, this message translates to:
  /// **'Platform not supported'**
  String get acquisitionPermissionPlatformNotSupported;

  /// Shown when the storage permission was permanently denied and only the system settings can grant it
  ///
  /// In en, this message translates to:
  /// **'Please enable storage permission in settings'**
  String get acquisitionPermissionStorageEnableInSettings;

  /// Shown when the storage permission was denied and the file the user picked cannot be read
  ///
  /// In en, this message translates to:
  /// **'Storage permission is required to add items'**
  String get acquisitionPermissionStorageRequired;

  /// The release-build error surface carina's shell renders in place of a widget that failed to build
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get bootstrapErrorSurfaceMessage;

  /// Button that saves the address typed into the add-source dialog
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get catalogAddSourceAction;

  /// Placeholder of the field a new source's address is typed into
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get catalogAddSourceHint;

  /// Title of the dialog that saves a new source
  ///
  /// In en, this message translates to:
  /// **'Add Catalog'**
  String get catalogAddSourceTitle;

  /// Shown in the add-source dialog when the address typed in answered nothing a source implementation could read
  ///
  /// In en, this message translates to:
  /// **'That address did not answer.'**
  String get catalogAddSourceUnreachable;

  /// Chip naming the author grouping axis
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get catalogAxisAuthor;

  /// Chip naming the language grouping axis
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get catalogAxisLanguage;

  /// Chip naming the subject grouping axis
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get catalogAxisSubject;

  /// Button on an ending only a different address could clear
  ///
  /// In en, this message translates to:
  /// **'Back to the front page'**
  String get catalogBackToFrontPage;

  /// Tooltip of the control that leaves the header's search field
  ///
  /// In en, this message translates to:
  /// **'Cancel search'**
  String get catalogCancelSearch;

  /// Button that leaves a search
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get catalogClearSearch;

  /// Button that clears the kind answer on the screen where both answers emptied the list
  ///
  /// In en, this message translates to:
  /// **'Drop the kind'**
  String get catalogDropKind;

  /// Button that clears the language answer on the screen where both answers emptied the list
  ///
  /// In en, this message translates to:
  /// **'Drop the language'**
  String get catalogDropLanguage;

  /// Body of the screen a source gives when both filter answers together empty the list
  ///
  /// In en, this message translates to:
  /// **'{source} has {kind}, and it has {language} items. It has none that are both.'**
  String catalogEmptyBothBody(String source, String kind, String language);

  /// Title of the screen a source gives when it holds each of the two things asked for and nothing that is both
  ///
  /// In en, this message translates to:
  /// **'No {kind} in {language}'**
  String catalogEmptyBothTitle(String kind, String language);

  /// Ending for a request that never reached the source
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get catalogErrorNetwork;

  /// Ending for a request the source refused because it is overloaded
  ///
  /// In en, this message translates to:
  /// **'{source} is busy right now.'**
  String catalogFailBusy(String source);

  /// Ending for a request whose address the source no longer serves
  ///
  /// In en, this message translates to:
  /// **'{source} no longer has {what}.'**
  String catalogFailGone(String source, String what);

  /// Ending for a request the source refused outright
  ///
  /// In en, this message translates to:
  /// **'{source} would not open {what}.'**
  String catalogFailRefused(String source, String what);

  /// Ending for a request the source answered with an authentication demand
  ///
  /// In en, this message translates to:
  /// **'{source} asks for a sign-in this app cannot give yet.'**
  String catalogFailSignIn(String source);

  /// Ending for a response whose body the app's own source implementation could not parse
  ///
  /// In en, this message translates to:
  /// **'{host} answered with something this app could not read.'**
  String catalogFailUnreadable(String host);

  /// What a failure sentence calls the level that failed when the source's own front page is the one that would not open
  ///
  /// In en, this message translates to:
  /// **'the front page'**
  String get catalogFrontPage;

  /// Heading of the group holding the rows that carry no value for the chosen axis
  ///
  /// In en, this message translates to:
  /// **'Everything else'**
  String get catalogGroupEverythingElse;

  /// Line above a flat list the app grouped itself, naming how many rows and which axis
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The item on this screen, by {axis}} other{The {count} items on this screen, by {axis}}}'**
  String catalogGroupedBy(int count, String axis);

  /// Shown when a level the source served holds no rows at all
  ///
  /// In en, this message translates to:
  /// **'{crumb} is empty.'**
  String catalogLevelEmpty(String crumb);

  /// Heading of the item page section holding the related links the source published
  ///
  /// In en, this message translates to:
  /// **'More from this catalog'**
  String get catalogMoreFromSource;

  /// Heading of the item page section holding what the source filed around its summary
  ///
  /// In en, this message translates to:
  /// **'More information'**
  String get catalogMoreInformation;

  /// Shown on an item page the source published no acquisition link for
  ///
  /// In en, this message translates to:
  /// **'No download formats available'**
  String get catalogNothingToAcquire;

  /// Shown when a source's front page carries neither ways in nor rows
  ///
  /// In en, this message translates to:
  /// **'{source} published nothing to show.'**
  String catalogNothingToShow(String source);

  /// Shown on an item page when every file the source published for the item is in a format the app cannot open. {source} is the source's own name and {format} the app's word for the file; neither is translated.
  ///
  /// In en, this message translates to:
  /// **'{source} published this only as {format}, which this app cannot open.'**
  String catalogOnlyUnsupportedFormat(String source, String format);

  /// Heading of the item page section holding the acquisition links the primary button does not take
  ///
  /// In en, this message translates to:
  /// **'Other formats'**
  String get catalogOtherFormats;

  /// First line of a filter picker whose question the source cannot answer, so the app narrows the rows on screen
  ///
  /// In en, this message translates to:
  /// **'This app narrows the items on this screen. The rest of the catalog is unchanged.'**
  String get catalogPickerHeaderAppAnswers;

  /// First line of a filter picker whose question the source answers through its own query token
  ///
  /// In en, this message translates to:
  /// **'{source} answers this itself, so the whole catalog is narrowed.'**
  String catalogPickerHeaderSourceAnswers(String source);

  /// The kind pill while the question is unanswered, and the label of the tap that drops the answer
  ///
  /// In en, this message translates to:
  /// **'Anything'**
  String get catalogPillAnyKind;

  /// The language pill while the question is unanswered, and the label of the tap that drops the answer
  ///
  /// In en, this message translates to:
  /// **'Any language'**
  String get catalogPillAnyLanguage;

  /// The kind pill carrying its answer, which is the app's own word for that kind
  ///
  /// In en, this message translates to:
  /// **'Kind · {kind}'**
  String catalogPillKindAnswer(String kind);

  /// The language pill carrying its answer
  ///
  /// In en, this message translates to:
  /// **'Language · {language}'**
  String catalogPillLanguageAnswer(String language);

  /// Label of the control that takes a saved source off the list
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get catalogRemoveSource;

  /// Line above the answer to a search the reader typed
  ///
  /// In en, this message translates to:
  /// **'Results for “{query}”'**
  String catalogResultsFor(String query);

  /// Subtitle of a saved source that did not answer when it was probed
  ///
  /// In en, this message translates to:
  /// **'{host} · not answering today'**
  String catalogRowNotAnswering(String host);

  /// Placeholder of the search field drawn where a source published a search service
  ///
  /// In en, this message translates to:
  /// **'Search this catalog'**
  String get catalogSearchHint;

  /// Shown when a search the source answered returned no rows
  ///
  /// In en, this message translates to:
  /// **'Nothing in {source} matches “{query}”.'**
  String catalogSearchNothingFound(String source, String query);

  /// Tooltip of the header control that opens the search field
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get catalogSearchTooltip;

  /// Shown in the add-source dialog when the address typed in is one the list already holds
  ///
  /// In en, this message translates to:
  /// **'{source} is already in your list'**
  String catalogSourceAlreadySaved(String source);

  /// Half-line appended when the app, not the source, narrowed what is on screen
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} of the {total} on this screen} other{{n} of the {total} on this screen}}'**
  String catalogStatusAppNarrowed(int n, int total);

  /// Line above a level deeper than a way in: the level's own title and the count the source itself wrote
  ///
  /// In en, this message translates to:
  /// **'{crumb} · {count}'**
  String catalogStatusCrumb(String crumb, String count);

  /// Line above a list the source itself narrowed, by the kind of list it is; the 'other' branch is the line for a source that can narrow nothing
  ///
  /// In en, this message translates to:
  /// **'{listKind, select, wayIn{{source}\'s {language} items in {wayIn}} crumb{{crumb} · {language} only, from the catalog} search{{source} searched its {kind} for “{query}”} other{One language, one kind: this catalog says so itself.}}'**
  String catalogStatusSourceNarrowed(
    String listKind,
    String source,
    String language,
    String wayIn,
    String crumb,
    String kind,
    String query,
  );

  /// Line above a way in's list, naming the way in and saying the rows are in the order the source published them
  ///
  /// In en, this message translates to:
  /// **'{wayIn} · the catalog\'s own order'**
  String catalogStatusWayIn(String wayIn);

  /// Title of the list of saved sources, and the action the source's name announces
  ///
  /// In en, this message translates to:
  /// **'Catalogs'**
  String get catalogSwitcherTitle;

  /// Announced for the trail's first crumb, which is a glyph on screen
  ///
  /// In en, this message translates to:
  /// **'{source} front page'**
  String catalogTrailFrontPage(String source);

  /// Button on an ending that repeating the same request could clear
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get catalogTryAgain;

  /// Row at the foot of an item page opening the page the source published for that item
  ///
  /// In en, this message translates to:
  /// **'Visit {source}'**
  String catalogVisitWebsite(String source);

  /// Label of the collection context-menu row that opens an item's details for editing
  ///
  /// In en, this message translates to:
  /// **'Edit Details'**
  String get collectionActionEdit;

  /// Screen-reader label on the collection's add button, which expands into the ways an item enters the collection
  ///
  /// In en, this message translates to:
  /// **'Open add options'**
  String get collectionFabOpenActions;

  /// Label of the chip that clears a collection's filter dimension, when the app declares no wording of its own
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get collectionFilterAll;

  /// Warning row the collection's add button appends while the device has no connection
  ///
  /// In en, this message translates to:
  /// **'Offline mode'**
  String get collectionOfflineMode;

  /// Placeholder in the collection app bar's search field, when the app names no fields of its own
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get collectionSearchHint;

  /// Tooltip on the collection app bar's button that opens the sort dimensions
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get collectionSortTooltip;

  /// Label of a dialog action that abandons what it opened
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Screen-reader label on a failed download's retry affordance
  ///
  /// In en, this message translates to:
  /// **'Download failed. Double tap to retry.'**
  String get commonDownloadFailedRetry;

  /// Title of a generic error surface
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get commonError;

  /// Label of the single dismiss action on a tip or guidance note
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get commonGotIt;

  /// Accessibility label on a loading placeholder
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// Label of the action that retries a failed operation
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Stand-in for an item title or subtitle that is missing
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get commonUnknown;

  /// Screen-reader label of the spotlight's forward affordance, which moves to the next step of a sequence
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get guidanceNextStep;

  /// Screen-reader label of the spotlight's back affordance, which returns to the previous step of a sequence
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get guidancePreviousStep;

  /// Leaves a spotlight sequence without finishing it. Shown as the spotlight’s only text control
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get guidanceSkip;

  /// Title of the FAQ view, and the default label of the hub row that opens it
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get helpFaq;

  /// Shown in place of the FAQ list when the search query matches no question
  ///
  /// In en, this message translates to:
  /// **'No matching questions found.'**
  String get helpFaqNoResults;

  /// Placeholder in the FAQ view's search field
  ///
  /// In en, this message translates to:
  /// **'Search questions...'**
  String get helpFaqSearchHint;

  /// Title of the help sheet while the hub is showing
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// Line shown on the paywall when the last purchase or restore failed
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get monetizationPaywallError;

  /// Label of the paywall's buy button; the price is appended when the store supplied one
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get monetizationPaywallPurchaseButton;

  /// Label of the paywall's restore button, which the app stores require to be always present
  ///
  /// In en, this message translates to:
  /// **'Restore purchase'**
  String get monetizationPaywallRestoreButton;

  /// Toast shown when a purchase the user started resolved into a restore of one they already owned
  ///
  /// In en, this message translates to:
  /// **'Welcome back. Everything is unlocked again.'**
  String get monetizationPaywallRestoredOnPurchaseToast;

  /// Label of the paywall's retry button, shown when the store did not load
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get monetizationPaywallStoreRetry;

  /// Notice shown on the paywall when the store is unreachable
  ///
  /// In en, this message translates to:
  /// **'Unable to load purchase options. Please try again.'**
  String get monetizationPaywallStoreUnavailable;

  /// Label of the paywall's buy button under the subscription strategy; the price is appended when the store supplied one
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get monetizationPaywallSubscribeButton;

  /// Caption under the paywall title
  ///
  /// In en, this message translates to:
  /// **'One purchase, yours for good'**
  String get monetizationPaywallSubtitle;

  /// Title of the paywall sheet
  ///
  /// In en, this message translates to:
  /// **'Unlock everything'**
  String get monetizationPaywallTitle;

  /// Toast shown when a restore found nothing to restore
  ///
  /// In en, this message translates to:
  /// **'No purchase found'**
  String get monetizationRestoreNotFoundToast;

  /// Label of the restore action in the monetization settings section
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get monetizationRestorePurchasesAction;

  /// Toast shown when a restore returned an owned purchase
  ///
  /// In en, this message translates to:
  /// **'Purchase restored'**
  String get monetizationRestoreSuccessToast;

  /// Title of the monetization section of settings
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get monetizationSectionTitle;

  /// Status shown to a user who has not paid
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get monetizationStatusFree;

  /// Label of the status row in the monetization settings section
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get monetizationStatusLabel;

  /// Status shown to a user who has paid
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get monetizationStatusUnlocked;

  /// Body of the dialog that offers the unlock after the user finished something
  ///
  /// In en, this message translates to:
  /// **'Unlock everything with a one-time purchase.'**
  String get monetizationUnlockNudgeBody;

  /// Call to action of the unlock nudge, which opens the paywall
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get monetizationUnlockNudgeCta;

  /// Dismiss action of the unlock nudge
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get monetizationUnlockNudgeDismiss;

  /// Title of the dialog that offers the unlock after the user finished something
  ///
  /// In en, this message translates to:
  /// **'Enjoyed that?'**
  String get monetizationUnlockNudgeTitle;

  /// Tooltip and screen-reader label of the viewer top bar's close button
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get viewerCloseTooltip;

  /// Tooltip and screen-reader label of the viewer bottom bar's contents button, which opens the app-supplied contents sheet or the page dock
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get viewerContentsTooltip;

  /// Tooltip and screen-reader label of the viewer navigation button that jumps to the next section, shown only when the renderer has sections
  ///
  /// In en, this message translates to:
  /// **'Next section'**
  String get viewerNextSectionTooltip;

  /// Tooltip and screen-reader label of the viewer navigation button that steps one unit forward
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get viewerNextUnitTooltip;

  /// Tooltip and screen-reader label of the viewer navigation button that jumps to the previous section, shown only when the renderer has sections
  ///
  /// In en, this message translates to:
  /// **'Previous section'**
  String get viewerPreviousSectionTooltip;

  /// Tooltip and screen-reader label of the viewer navigation button that steps one unit back
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get viewerPreviousUnitTooltip;

  /// Position readout in the viewer bottom bar, as a whole percentage of the item. The percent sign is part of the translation because its position and spacing differ by locale
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String viewerProgressPercent(int percent);

  /// Tooltip and screen-reader label of the viewer top bar's settings button, which opens the app-supplied settings sheet
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get viewerSettingsTooltip;

  /// Screen-reader label of the page dock's meta strip, announcing the current unit out of the total
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String viewerUnitOfUnits(int current, int total);
}

class _CarinaLocalizationsDelegate
    extends LocalizationsDelegate<CarinaLocalizations> {
  const _CarinaLocalizationsDelegate();

  @override
  Future<CarinaLocalizations> load(Locale locale) {
    return SynchronousFuture<CarinaLocalizations>(
      lookupCarinaLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'be',
    'bg',
    'bs',
    'ca',
    'cs',
    'cy',
    'da',
    'de',
    'el',
    'en',
    'es',
    'et',
    'eu',
    'fi',
    'fr',
    'ga',
    'gl',
    'he',
    'hi',
    'hr',
    'hu',
    'id',
    'is',
    'it',
    'ja',
    'ko',
    'lb',
    'lt',
    'lv',
    'mk',
    'mt',
    'nb',
    'nl',
    'pl',
    'pt',
    'ro',
    'ru',
    'sk',
    'sl',
    'sq',
    'sr',
    'sv',
    'th',
    'tr',
    'uk',
    'ur',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_CarinaLocalizationsDelegate old) => false;
}

CarinaLocalizations lookupCarinaLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return CarinaLocalizationsPtBr();
        }
        break;
      }
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'TW':
            return CarinaLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return CarinaLocalizationsAr();
    case 'be':
      return CarinaLocalizationsBe();
    case 'bg':
      return CarinaLocalizationsBg();
    case 'bs':
      return CarinaLocalizationsBs();
    case 'ca':
      return CarinaLocalizationsCa();
    case 'cs':
      return CarinaLocalizationsCs();
    case 'cy':
      return CarinaLocalizationsCy();
    case 'da':
      return CarinaLocalizationsDa();
    case 'de':
      return CarinaLocalizationsDe();
    case 'el':
      return CarinaLocalizationsEl();
    case 'en':
      return CarinaLocalizationsEn();
    case 'es':
      return CarinaLocalizationsEs();
    case 'et':
      return CarinaLocalizationsEt();
    case 'eu':
      return CarinaLocalizationsEu();
    case 'fi':
      return CarinaLocalizationsFi();
    case 'fr':
      return CarinaLocalizationsFr();
    case 'ga':
      return CarinaLocalizationsGa();
    case 'gl':
      return CarinaLocalizationsGl();
    case 'he':
      return CarinaLocalizationsHe();
    case 'hi':
      return CarinaLocalizationsHi();
    case 'hr':
      return CarinaLocalizationsHr();
    case 'hu':
      return CarinaLocalizationsHu();
    case 'id':
      return CarinaLocalizationsId();
    case 'is':
      return CarinaLocalizationsIs();
    case 'it':
      return CarinaLocalizationsIt();
    case 'ja':
      return CarinaLocalizationsJa();
    case 'ko':
      return CarinaLocalizationsKo();
    case 'lb':
      return CarinaLocalizationsLb();
    case 'lt':
      return CarinaLocalizationsLt();
    case 'lv':
      return CarinaLocalizationsLv();
    case 'mk':
      return CarinaLocalizationsMk();
    case 'mt':
      return CarinaLocalizationsMt();
    case 'nb':
      return CarinaLocalizationsNb();
    case 'nl':
      return CarinaLocalizationsNl();
    case 'pl':
      return CarinaLocalizationsPl();
    case 'pt':
      return CarinaLocalizationsPt();
    case 'ro':
      return CarinaLocalizationsRo();
    case 'ru':
      return CarinaLocalizationsRu();
    case 'sk':
      return CarinaLocalizationsSk();
    case 'sl':
      return CarinaLocalizationsSl();
    case 'sq':
      return CarinaLocalizationsSq();
    case 'sr':
      return CarinaLocalizationsSr();
    case 'sv':
      return CarinaLocalizationsSv();
    case 'th':
      return CarinaLocalizationsTh();
    case 'tr':
      return CarinaLocalizationsTr();
    case 'uk':
      return CarinaLocalizationsUk();
    case 'ur':
      return CarinaLocalizationsUr();
    case 'vi':
      return CarinaLocalizationsVi();
    case 'zh':
      return CarinaLocalizationsZh();
  }

  throw FlutterError(
    'CarinaLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
