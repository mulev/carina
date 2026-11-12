// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class CarinaLocalizationsUr extends CarinaLocalizations {
  CarinaLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'پھر بھی شامل کریں';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '\"$title\" کھولیں';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'یہ آئٹم آپ کے مجموعے میں پہلے سے موجود ایک آئٹم سے میل کھاتا ہے۔';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'یہ آئٹم پہلے سے آپ کے مجموعے میں موجود ہے۔';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'یہ آئٹم شاید پہلے سے آپ کے مجموعے میں موجود ہے۔';

  @override
  String get acquisitionDuplicateSheetTitle =>
      'پہلے سے آپ کے مجموعے میں موجود ہے';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'پلیٹ فارم غیر معاون ہے';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'براہ کرم ترتیبات میں اسٹوریج کی اجازت فعال کریں';

  @override
  String get acquisitionPermissionStorageRequired =>
      'آئٹمز شامل کرنے کے لیے اسٹوریج کی اجازت درکار ہے';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get catalogAddSourceAction => 'شامل کریں';

  @override
  String get catalogAddSourceHint => 'پتہ';

  @override
  String get catalogAddSourceTitle => 'کیٹلاگ شامل کریں';

  @override
  String get catalogAddSourceUnreachable => 'اس پتے نے جواب نہیں دیا۔';

  @override
  String get catalogAxisAuthor => 'مصنف';

  @override
  String get catalogAxisLanguage => 'زبان';

  @override
  String get catalogAxisSubject => 'موضوع';

  @override
  String get catalogBackToFrontPage => 'مرکزی صفحہ پر واپس';

  @override
  String get catalogCancelSearch => 'تلاش منسوخ کریں';

  @override
  String get catalogClearSearch => 'تلاش صاف کریں';

  @override
  String get catalogDropKind => 'قسم ہٹائیں';

  @override
  String get catalogDropLanguage => 'زبان ہٹائیں';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source میں $kind ہیں، اور $language میں آئٹمز بھی ہیں۔ لیکن ایسا کچھ نہیں جو دونوں ہو۔';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return '$language میں کوئی $kind نہیں';
  }

  @override
  String get catalogErrorNetwork => 'اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔';

  @override
  String catalogFailBusy(String source) {
    return '$source ابھی مصروف ہے۔';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source کے پاس $what اب نہیں ہے۔';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source نے $what نہیں کھولا۔';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source ایسا سائن اِن مانگتا ہے جو یہ ایپ ابھی نہیں دے سکتا۔';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host نے ایسا جواب دیا جو یہ ایپ پڑھ نہیں سکا۔';
  }

  @override
  String get catalogFrontPage => 'مرکزی صفحہ';

  @override
  String get catalogGroupEverythingElse => 'باقی سب';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اس اسکرین پر $count آئٹمز، بلحاظ $axis',
      one: 'اس اسکرین پر $count آئٹم، بلحاظ $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb میں کچھ نہیں ہے۔';
  }

  @override
  String get catalogMoreFromSource => 'اس فہرست سے مزید';

  @override
  String get catalogMoreInformation => 'مزید معلومات';

  @override
  String get catalogNothingToAcquire => 'کوئی ڈاؤن لوڈ فارمیٹ دستیاب نہیں';

  @override
  String catalogNothingToShow(String source) {
    return '$source نے دکھانے کے لیے کچھ شائع نہیں کیا۔';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source نے یہ صرف $format میں شائع کیا ہے، جسے یہ ایپ نہیں کھول سکتی۔';
  }

  @override
  String get catalogOtherFormats => 'دیگر فارمیٹ';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'یہ ایپ صرف اس اسکرین کی آئٹمز محدود کرتا ہے۔ باقی کیٹلاگ ویسا ہی رہتا ہے۔';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source خود اس کا جواب دیتا ہے، اس لیے پورا کیٹلاگ محدود ہو جاتا ہے۔';
  }

  @override
  String get catalogPillAnyKind => 'سب کچھ';

  @override
  String get catalogPillAnyLanguage => 'کوئی بھی زبان';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'قسم · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'زبان · $language';
  }

  @override
  String get catalogRemoveSource => 'ہٹائیں';

  @override
  String catalogResultsFor(String query) {
    return '”$query“ کے نتائج';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · آج جواب نہیں دے رہا';
  }

  @override
  String get catalogSearchHint => 'اس فہرست میں تلاش کریں';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$source میں ”$query“ سے مماثل کچھ نہیں ملا۔';
  }

  @override
  String get catalogSearchTooltip => 'تلاش';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source پہلے سے آپ کی فہرست میں موجود ہے';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'اس اسکرین پر $total میں سے $n',
      one: 'اس اسکرین پر $total میں سے $n',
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
      'wayIn': '$source کی $language آئٹمز $wayIn میں',
      'crumb': '$crumb · کیٹلاگ کے مطابق صرف $language میں',
      'search': '$source نے اپنے $kind میں ”$query“ تلاش کیا',
      'other': 'ایک زبان، ایک فائل کی قسم: یہ کیٹلاگ خود کہتا ہے۔',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · کیٹلاگ کی اپنی ترتیب';
  }

  @override
  String get catalogSwitcherTitle => 'کیٹلاگ';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source کا مرکزی صفحہ';
  }

  @override
  String get catalogTryAgain => 'دوبارہ کوشش کریں';

  @override
  String catalogVisitWebsite(String source) {
    return '$source پر جائیں';
  }

  @override
  String get collectionActionEdit => 'تفصیلات ترمیم کریں';

  @override
  String get collectionFabOpenActions => 'شامل کرنے کے اختیارات کھولیں';

  @override
  String get collectionFilterAll => 'سب';

  @override
  String get collectionOfflineMode => 'آف لائن موڈ';

  @override
  String get collectionSearchHint => 'تلاش';

  @override
  String get collectionSortTooltip => 'ترتیب دیں';

  @override
  String get commonCancel => 'منسوخ کریں';

  @override
  String get commonDownloadFailedRetry =>
      'ڈاؤن لوڈ ناکام۔ دوبارہ کوشش کے لیے دو بار تھپتھپائیں۔';

  @override
  String get commonError => 'غلطی';

  @override
  String get commonGotIt => 'سمجھ گیا';

  @override
  String get commonLoading => 'لوڈ ہو رہا ہے...';

  @override
  String get commonRetry => 'دوبارہ کوشش کریں';

  @override
  String get commonUnknown => 'نامعلوم';

  @override
  String get guidanceNextStep => 'آگے';

  @override
  String get guidancePreviousStep => 'پیچھے';

  @override
  String get guidanceSkip => 'چھوڑیں';

  @override
  String get helpFaq => 'عام سوالات';

  @override
  String get helpFaqNoResults => 'کوئی مماثل سوال نہیں ملا۔';

  @override
  String get helpFaqSearchHint => 'سوالات تلاش کریں...';

  @override
  String get helpTitle => 'مدد';

  @override
  String get monetizationPaywallError =>
      'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get monetizationPaywallPurchaseButton => 'کھولیں';

  @override
  String get monetizationPaywallRestoreButton => 'خریداری بحال کریں';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'واپسی مبارک۔ سب کچھ دوبارہ کھل گیا ہے۔';

  @override
  String get monetizationPaywallStoreRetry => 'دوبارہ کوشش کریں';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'خریداری کے اختیارات لوڈ نہیں ہو سکے۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get monetizationPaywallSubscribeButton => 'رکنیت لیں';

  @override
  String get monetizationPaywallSubtitle =>
      'ایک بار کی خریداری، ہمیشہ کے لیے آپ کی';

  @override
  String get monetizationPaywallTitle => 'سب کچھ کھولیں';

  @override
  String get monetizationRestoreNotFoundToast => 'کوئی خریداری نہیں ملی';

  @override
  String get monetizationRestorePurchasesAction => 'خریداری بحال کریں';

  @override
  String get monetizationRestoreSuccessToast => 'خریداری بحال ہوگئی';

  @override
  String get monetizationSectionTitle => 'پریمیم';

  @override
  String get monetizationStatusFree => 'مفت';

  @override
  String get monetizationStatusLabel => 'حیثیت';

  @override
  String get monetizationStatusUnlocked => 'غیر مقفل';

  @override
  String get monetizationUnlockNudgeBody =>
      'ایک بار کی خریداری سے سب کچھ کھولیں۔';

  @override
  String get monetizationUnlockNudgeCta => 'کھولیں';

  @override
  String get monetizationUnlockNudgeDismiss => 'ابھی نہیں';

  @override
  String get monetizationUnlockNudgeTitle => 'پسند آیا؟';

  @override
  String get viewerCloseTooltip => 'بند کریں';

  @override
  String get viewerContentsTooltip => 'فہرست';

  @override
  String get viewerNextSectionTooltip => 'اگلا حصہ';

  @override
  String get viewerNextUnitTooltip => 'اگلا صفحہ';

  @override
  String get viewerPreviousSectionTooltip => 'پچھلا حصہ';

  @override
  String get viewerPreviousUnitTooltip => 'پچھلا صفحہ';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'ترتیبات';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$total میں سے صفحہ $current';
  }
}
