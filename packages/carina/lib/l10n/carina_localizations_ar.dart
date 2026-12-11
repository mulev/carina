// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class CarinaLocalizationsAr extends CarinaLocalizations {
  CarinaLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'إضافة على أي حال';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'فتح \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'يطابق هذا العنصر عنصرًا موجودًا في مجموعتك.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'هذا العنصر موجود بالفعل في مجموعتك.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'قد يكون هذا العنصر موجودًا بالفعل في مجموعتك.';

  @override
  String get acquisitionDuplicateSheetTitle => 'موجود في مجموعتك بالفعل';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'هذا الجهاز غير مدعوم';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'يرجى تفعيل إذن التخزين في الإعدادات';

  @override
  String get acquisitionPermissionStorageRequired =>
      'إذن الوصول إلى التخزين مطلوب لإضافة العناصر';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'حدث خطأ ما. يرجى المحاولة مجددًا.';

  @override
  String get catalogAddSourceAction => 'إضافة';

  @override
  String get catalogAddSourceHint => 'العنوان';

  @override
  String get catalogAddSourceTitle => 'إضافة كتالوج';

  @override
  String get catalogAddSourceUnreachable => 'لم يستجب هذا العنوان.';

  @override
  String get catalogAxisAuthor => 'المؤلف';

  @override
  String get catalogAxisLanguage => 'اللغة';

  @override
  String get catalogAxisSubject => 'الموضوع';

  @override
  String get catalogBackToFrontPage => 'العودة إلى الصفحة الرئيسية';

  @override
  String get catalogCancelSearch => 'إلغاء البحث';

  @override
  String get catalogClearSearch => 'مسح البحث';

  @override
  String get catalogDropKind => 'إلغاء النوع';

  @override
  String get catalogDropLanguage => 'إلغاء اللغة';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'في $source توجد $kind، وتوجد عناصر بـ$language. لكن لا شيء يجمع بين الاثنين.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'لا توجد $kind بـ$language';
  }

  @override
  String get catalogErrorNetwork => 'تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String catalogFailBusy(String source) {
    return '$source مشغول الآن.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source لم يعد لديه $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source لم يفتح $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source يطلب تسجيل دخول لا يستطيع هذا التطبيق تقديمه بعد.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host أجاب بشيء لم يستطع هذا التطبيق قراءته.';
  }

  @override
  String get catalogFrontPage => 'الصفحة الرئيسية';

  @override
  String get catalogGroupEverythingElse => 'كل ما تبقّى';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر على هذه الشاشة، حسب $axis',
      many: '$count عنصرًا على هذه الشاشة، حسب $axis',
      few: '$count عناصر على هذه الشاشة، حسب $axis',
      two: 'عنصران على هذه الشاشة، حسب $axis',
      one: 'عنصر واحد على هذه الشاشة، حسب $axis',
      zero: 'لا عناصر على هذه الشاشة، حسب $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'لا يوجد شيء في $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'المزيد من هذا الفهرس';

  @override
  String get catalogMoreInformation => 'مزيد من المعلومات';

  @override
  String get catalogNothingToAcquire => 'لا تتوفر تنسيقات تنزيل';

  @override
  String catalogNothingToShow(String source) {
    return 'لم ينشر $source أي شيء لعرضه.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return 'لم ينشر $source هذا إلا بتنسيق $format، وهو تنسيق لا يستطيع هذا التطبيق فتحه.';
  }

  @override
  String get catalogOtherFormats => 'صيغ أخرى';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'يضيّق هذا التطبيق نطاق العناصر في هذه الشاشة فقط، وبقية الفهرس كما هي.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return 'يتكفّل $source بهذا بنفسه، فيضيق نطاق الفهرس كله.';
  }

  @override
  String get catalogPillAnyKind => 'أي شيء';

  @override
  String get catalogPillAnyLanguage => 'كل اللغات';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'النوع · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'اللغة · $language';
  }

  @override
  String get catalogRemoveSource => 'إزالة';

  @override
  String catalogResultsFor(String query) {
    return 'نتائج البحث عن «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · لا يستجيب اليوم';
  }

  @override
  String get catalogSearchHint => 'ابحث في هذا الفهرس';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'لا يوجد في $source ما يطابق «$query».';
  }

  @override
  String get catalogSearchTooltip => 'بحث';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source موجود بالفعل في قائمتك';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n من $total في هذه الشاشة',
      many: '$n من $total في هذه الشاشة',
      few: '$n من $total في هذه الشاشة',
      two: '$n من $total في هذه الشاشة',
      one: '$n من $total في هذه الشاشة',
      zero: '$n من $total في هذه الشاشة',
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
      'wayIn': 'عناصر $source باللغة $language في $wayIn',
      'crumb': '$crumb · باللغة $language فقط، من الفهرس',
      'search': 'بحث $source في $kind عن «$query»',
      'other': 'لغة واحدة ونوع ملف واحد: هذا ما يقوله الفهرس نفسه.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · ترتيب الفهرس نفسه';
  }

  @override
  String get catalogSwitcherTitle => 'الفهارس';

  @override
  String catalogTrailFrontPage(String source) {
    return 'الصفحة الرئيسية لـ $source';
  }

  @override
  String get catalogTryAgain => 'أعد المحاولة';

  @override
  String catalogVisitWebsite(String source) {
    return 'زيارة $source';
  }

  @override
  String get collectionActionEdit => 'تعديل التفاصيل';

  @override
  String get collectionFabOpenActions => 'فتح خيارات الإضافة';

  @override
  String get collectionFilterAll => 'الكل';

  @override
  String get collectionOfflineMode => 'وضع عدم الاتصال';

  @override
  String get collectionSearchHint => 'بحث';

  @override
  String get collectionSortTooltip => 'فرز';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonDownloadFailedRetry =>
      'فشل التنزيل. انقر نقرًا مزدوجًا لإعادة المحاولة.';

  @override
  String get commonError => 'خطأ';

  @override
  String get commonGotIt => 'حسنًا';

  @override
  String get commonLoading => 'جارٍ التحميل...';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonUnknown => 'غير معروف';

  @override
  String get guidanceNextStep => 'التالي';

  @override
  String get guidancePreviousStep => 'السابق';

  @override
  String get guidanceSkip => 'تخطي';

  @override
  String get helpFaq => 'الأسئلة الشائعة';

  @override
  String get helpFaqNoResults => 'لم يتم العثور على أسئلة مطابقة.';

  @override
  String get helpFaqSearchHint => 'ابحث في الأسئلة...';

  @override
  String get helpTitle => 'مساعدة';

  @override
  String get monetizationPaywallError => 'حدث خطأ ما. يرجى المحاولة مجددًا.';

  @override
  String get monetizationPaywallPurchaseButton => 'افتح';

  @override
  String get monetizationPaywallRestoreButton => 'استعادة الشراء';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'مرحبًا بعودتك. كل شيء مفتوح من جديد.';

  @override
  String get monetizationPaywallStoreRetry => 'أعد المحاولة';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'تعذّر تحميل خيارات الشراء. يرجى المحاولة مرة أخرى.';

  @override
  String get monetizationPaywallSubscribeButton => 'اشترك';

  @override
  String get monetizationPaywallSubtitle => 'عملية شراء واحدة، ملكك للأبد';

  @override
  String get monetizationPaywallTitle => 'افتح كل شيء';

  @override
  String get monetizationRestoreNotFoundToast => 'لم يُعثر على مشتريات';

  @override
  String get monetizationRestorePurchasesAction => 'استعادة المشتريات';

  @override
  String get monetizationRestoreSuccessToast => 'تمت استعادة الشراء';

  @override
  String get monetizationSectionTitle => 'بريميوم';

  @override
  String get monetizationStatusFree => 'مجاني';

  @override
  String get monetizationStatusLabel => 'الحالة';

  @override
  String get monetizationStatusUnlocked => 'مفتوح';

  @override
  String get monetizationUnlockNudgeBody => 'افتح كل شيء بعملية شراء واحدة.';

  @override
  String get monetizationUnlockNudgeCta => 'افتح';

  @override
  String get monetizationUnlockNudgeDismiss => 'ليس الآن';

  @override
  String get monetizationUnlockNudgeTitle => 'هل أعجبك؟';

  @override
  String get viewerCloseTooltip => 'إغلاق';

  @override
  String get viewerContentsTooltip => 'المحتويات';

  @override
  String get viewerNextSectionTooltip => 'القسم التالي';

  @override
  String get viewerNextUnitTooltip => 'الصفحة التالية';

  @override
  String get viewerPreviousSectionTooltip => 'القسم السابق';

  @override
  String get viewerPreviousUnitTooltip => 'الصفحة السابقة';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'الإعدادات';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'الصفحة $current من $total';
  }
}
