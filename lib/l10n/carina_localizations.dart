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
