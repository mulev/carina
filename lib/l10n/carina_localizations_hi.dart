// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class CarinaLocalizationsHi extends CarinaLocalizations {
  CarinaLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'फिर भी जोड़ें';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '\"$title\" खोलें';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'यह आइटम आपके संग्रह में पहले से मौजूद एक आइटम से मेल खाता है।';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'यह आइटम पहले से ही आपके संग्रह में है।';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'यह आइटम शायद पहले से ही आपके संग्रह में है।';

  @override
  String get acquisitionDuplicateSheetTitle => 'पहले से आपके संग्रह में है';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'प्लेटफ़ॉर्म समर्थित नहीं है';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'कृपया सेटिंग में स्टोरेज अनुमति सक्षम करें';

  @override
  String get acquisitionPermissionStorageRequired =>
      'आइटम जोड़ने के लिए स्टोरेज अनुमति आवश्यक है';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'कुछ गलत हो गया। कृपया फिर से प्रयास करें।';

  @override
  String get catalogAddSourceAction => 'जोड़ें';

  @override
  String get catalogAddSourceHint => 'पता';

  @override
  String get catalogAddSourceTitle => 'कैटलॉग जोड़ें';

  @override
  String get catalogAddSourceUnreachable => 'उस पते ने जवाब नहीं दिया।';

  @override
  String get catalogAxisAuthor => 'लेखक';

  @override
  String get catalogAxisLanguage => 'भाषा';

  @override
  String get catalogAxisSubject => 'विषय';

  @override
  String get catalogBackToFrontPage => 'मुख पृष्ठ पर लौटें';

  @override
  String get catalogCancelSearch => 'खोज रद्द करें';

  @override
  String get catalogClearSearch => 'खोज साफ करें';

  @override
  String get catalogDropKind => 'प्रकार हटाएँ';

  @override
  String get catalogDropLanguage => 'भाषा हटाएँ';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source में $kind हैं, और $language में आइटम भी हैं. लेकिन ऐसा कुछ नहीं जो दोनों हो.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return '$language में कोई $kind नहीं';
  }

  @override
  String get catalogErrorNetwork => 'अपना कनेक्शन जाँचें और पुनः प्रयास करें।';

  @override
  String catalogFailBusy(String source) {
    return '$source अभी व्यस्त है।';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source के पास $what अब नहीं है।';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ने $what नहीं खोला।';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source ऐसा साइन-इन माँगता है जो यह ऐप अभी नहीं दे सकता।';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host ने ऐसा कुछ भेजा जिसे यह ऐप पढ़ नहीं सका।';
  }

  @override
  String get catalogFrontPage => 'मुख पृष्ठ';

  @override
  String get catalogGroupEverythingElse => 'बाकी सब';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस स्क्रीन पर $count आइटम, $axis के अनुसार',
      one: 'इस स्क्रीन पर $count आइटम, $axis के अनुसार',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb में कुछ नहीं है।';
  }

  @override
  String get catalogMoreFromSource => 'इस कैटलॉग से और';

  @override
  String get catalogMoreInformation => 'और जानकारी';

  @override
  String get catalogNothingToAcquire => 'कोई डाउनलोड प्रारूप उपलब्ध नहीं';

  @override
  String catalogNothingToShow(String source) {
    return '$source ने दिखाने के लिए कुछ प्रकाशित नहीं किया।';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source ने इसे सिर्फ़ $format में प्रकाशित किया है, जिसे यह ऐप नहीं खोल सकता.';
  }

  @override
  String get catalogOtherFormats => 'अन्य प्रारूप';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'यह ऐप सिर्फ़ इस स्क्रीन की आइटम छाँटता है. बाकी कैटलॉग वैसा ही रहता है.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source इसका जवाब खुद देता है, इसलिए पूरा कैटलॉग सीमित हो जाता है.';
  }

  @override
  String get catalogPillAnyKind => 'कुछ भी';

  @override
  String get catalogPillAnyLanguage => 'कोई भी भाषा';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'प्रकार · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'भाषा · $language';
  }

  @override
  String get catalogRemoveSource => 'हटाएँ';

  @override
  String catalogResultsFor(String query) {
    return '“$query” के परिणाम';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · आज जवाब नहीं दे रहा';
  }

  @override
  String get catalogSearchHint => 'इस कैटलॉग में खोजें';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$source में “$query” से मेल खाता कुछ नहीं है।';
  }

  @override
  String get catalogSearchTooltip => 'खोजें';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source पहले से आपकी सूची में है';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'इस स्क्रीन पर $total में से $n',
      one: 'इस स्क्रीन पर $total में से $n',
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
      'wayIn': '$source की $language आइटम $wayIn में',
      'crumb': '$crumb · कैटलॉग के अनुसार केवल $language में',
      'search': '$source ने अपने $kind में “$query” खोजा',
      'other': 'एक भाषा, एक फ़ाइल प्रकार: यह कैटलॉग खुद कहता है।',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · कैटलॉग का अपना क्रम';
  }

  @override
  String get catalogSwitcherTitle => 'कैटलॉग';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source का मुख पृष्ठ';
  }

  @override
  String get catalogTryAgain => 'फिर कोशिश करें';

  @override
  String catalogVisitWebsite(String source) {
    return '$source पर जाएँ';
  }

  @override
  String get collectionActionEdit => 'विवरण संपादित करें';

  @override
  String get collectionFabOpenActions => 'जोड़ने के विकल्प खोलें';

  @override
  String get collectionFilterAll => 'सभी';

  @override
  String get collectionOfflineMode => 'ऑफ़लाइन मोड';

  @override
  String get collectionSearchHint => 'खोजें';

  @override
  String get collectionSortTooltip => 'क्रमबद्ध करें';

  @override
  String get commonCancel => 'रद्द करें';

  @override
  String get commonDownloadFailedRetry =>
      'डाउनलोड विफल रहा. पुनः प्रयास के लिए दो बार टैप करें.';

  @override
  String get commonError => 'त्रुटि';

  @override
  String get commonGotIt => 'समझ गया';

  @override
  String get commonLoading => 'लोड हो रहा है...';

  @override
  String get commonRetry => 'पुनः प्रयास करें';

  @override
  String get commonUnknown => 'अज्ञात';

  @override
  String get guidanceNextStep => 'अगला';

  @override
  String get guidancePreviousStep => 'पीछे';

  @override
  String get guidanceSkip => 'छोड़ें';

  @override
  String get helpFaq => 'सामान्य प्रश्न';

  @override
  String get helpFaqNoResults => 'कोई मिलता-जुलता प्रश्न नहीं मिला।';

  @override
  String get helpFaqSearchHint => 'प्रश्न खोजें...';

  @override
  String get helpTitle => 'सहायता';

  @override
  String get monetizationPaywallError =>
      'कुछ गलत हो गया। कृपया फिर से प्रयास करें।';

  @override
  String get monetizationPaywallPurchaseButton => 'अनलॉक करें';

  @override
  String get monetizationPaywallRestoreButton => 'खरीद पुनर्स्थापित करें';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'वापसी पर स्वागत है। सब कुछ फिर से अनलॉक है।';

  @override
  String get monetizationPaywallStoreRetry => 'फिर कोशिश करें';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'खरीदारी विकल्प लोड नहीं हो सके। कृपया पुनः प्रयास करें।';

  @override
  String get monetizationPaywallSubscribeButton => 'सदस्यता लें';

  @override
  String get monetizationPaywallSubtitle => 'एक बार की खरीद, हमेशा के लिए आपकी';

  @override
  String get monetizationPaywallTitle => 'सब कुछ अनलॉक करें';

  @override
  String get monetizationRestoreNotFoundToast => 'कोई खरीदारी नहीं मिली';

  @override
  String get monetizationRestorePurchasesAction => 'खरीदारी पुनर्स्थापित करें';

  @override
  String get monetizationRestoreSuccessToast => 'खरीदारी पुनर्स्थापित हुई';

  @override
  String get monetizationSectionTitle => 'प्रीमियम';

  @override
  String get monetizationStatusFree => 'निःशुल्क';

  @override
  String get monetizationStatusLabel => 'स्थिति';

  @override
  String get monetizationStatusUnlocked => 'अनलॉक';

  @override
  String get monetizationUnlockNudgeBody =>
      'एकबारगी खरीद के साथ सब कुछ अनलॉक करें।';

  @override
  String get monetizationUnlockNudgeCta => 'अनलॉक करें';

  @override
  String get monetizationUnlockNudgeDismiss => 'अभी नहीं';

  @override
  String get monetizationUnlockNudgeTitle => 'पसंद आया?';

  @override
  String get viewerCloseTooltip => 'बंद करें';

  @override
  String get viewerContentsTooltip => 'विषय-सूची';

  @override
  String get viewerNextSectionTooltip => 'अगला अनुभाग';

  @override
  String get viewerNextUnitTooltip => 'अगला पृष्ठ';

  @override
  String get viewerPreviousSectionTooltip => 'पिछला अनुभाग';

  @override
  String get viewerPreviousUnitTooltip => 'पिछला पृष्ठ';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'सेटिंग';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$total में से पृष्ठ $current';
  }
}
