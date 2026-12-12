// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class CarinaLocalizationsHe extends CarinaLocalizations {
  CarinaLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'הוסף בכל מקרה';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'פתח את \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'פריט זה תואם לפריט שכבר קיים באוסף שלך.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'פריט זה כבר נמצא באוסף שלך.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'ייתכן שפריט זה כבר נמצא באוסף שלך.';

  @override
  String get acquisitionDuplicateSheetTitle => 'כבר נמצא באוסף שלך';

  @override
  String get acquisitionPermissionPlatformNotSupported => 'פלטפורמה אינה נתמכת';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'אנא הפעל הרשאת אחסון בהגדרות';

  @override
  String get acquisitionPermissionStorageRequired =>
      'נדרשת הרשאת אחסון להוספת פריטים';

  @override
  String get bootstrapErrorSurfaceMessage => 'משהו השתבש. אנא נסה שוב.';

  @override
  String get catalogAddSourceAction => 'הוספה';

  @override
  String get catalogAddSourceHint => 'כתובת';

  @override
  String get catalogAddSourceTitle => 'הוסף קטלוג';

  @override
  String get catalogAddSourceUnreachable => 'הכתובת הזו לא הגיבה.';

  @override
  String get catalogAxisAuthor => 'מחבר';

  @override
  String get catalogAxisLanguage => 'שפה';

  @override
  String get catalogAxisSubject => 'נושא';

  @override
  String get catalogBackToFrontPage => 'חזרה לעמוד הפתיחה';

  @override
  String get catalogCancelSearch => 'בטל חיפוש';

  @override
  String get catalogClearSearch => 'נקה חיפוש';

  @override
  String get catalogDropKind => 'ביטול הסוג';

  @override
  String get catalogDropLanguage => 'ביטול השפה';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'ב$source יש $kind, ויש פריטים ב$language. אבל אין שום דבר ששייך לשניהם.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'אין $kind ב$language';
  }

  @override
  String get catalogErrorNetwork => 'בדוק את החיבור ונסה שוב.';

  @override
  String catalogFailBusy(String source) {
    return '$source עמוס כרגע.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source כבר לא מציע את $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source לא פתח את $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source מבקש התחברות שהאפליקציה הזו עדיין לא יכול לספק.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host השיב במשהו שהאפליקציה הזו לא הצליחה לקרוא.';
  }

  @override
  String get catalogFrontPage => 'עמוד הפתיחה';

  @override
  String get catalogGroupEverythingElse => 'כל השאר';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count פריטים במסך הזה. קיבוץ: $axis',
      many: '$count פריטים במסך הזה. קיבוץ: $axis',
      two: '$count פריטים במסך הזה. קיבוץ: $axis',
      one: 'פריט אחד במסך הזה. קיבוץ: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'אין כלום ב$crumb.';
  }

  @override
  String get catalogMoreFromSource => 'עוד מהקטלוג הזה';

  @override
  String get catalogMoreInformation => 'מידע נוסף';

  @override
  String get catalogNothingToAcquire => 'אין פורמטי הורדה זמינים';

  @override
  String catalogNothingToShow(String source) {
    return '$source לא פרסם דבר להצגה.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source פרסם את זה בפורמט $format בלבד, והאפליקציה הזו לא יכולה לפתוח אותו.';
  }

  @override
  String get catalogOtherFormats => 'תבניות נוספות';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'האפליקציה הזו מסננת את הפריטים במסך הזה. שאר הקטלוג נשאר כמו שהוא.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source עונה על זה בעצמו, ולכן כל הקטלוג מסונן.';
  }

  @override
  String get catalogPillAnyKind => 'הכול';

  @override
  String get catalogPillAnyLanguage => 'כל השפות';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'סוג · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'שפה · $language';
  }

  @override
  String get catalogRemoveSource => 'הסרה';

  @override
  String catalogResultsFor(String query) {
    return 'תוצאות עבור ״$query״';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · לא מגיב היום';
  }

  @override
  String get catalogSearchHint => 'חיפוש בקטלוג הזה';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'אין ב$source דבר שתואם ל״$query״.';
  }

  @override
  String get catalogSearchTooltip => 'חיפוש';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source כבר קיים ברשימה שלך';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n מתוך $total במסך הזה',
      many: '$n מתוך $total במסך הזה',
      two: '$n מתוך $total במסך הזה',
      one: '$n מתוך $total במסך הזה',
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
      'wayIn': 'פריטים ב$language מתוך $source ב$wayIn',
      'crumb': '$crumb · ב$language בלבד, לפי הקטלוג',
      'search': '$source חיפש ״$query״ ב$kind שלו',
      'other': 'שפה אחת, סוג קובץ אחד: כך אומר הקטלוג עצמו.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · הסדר של הקטלוג עצמו';
  }

  @override
  String get catalogSwitcherTitle => 'קטלוגים';

  @override
  String catalogTrailFrontPage(String source) {
    return 'עמוד הבית של $source';
  }

  @override
  String get catalogTryAgain => 'לנסות שוב';

  @override
  String catalogVisitWebsite(String source) {
    return 'מעבר אל $source';
  }

  @override
  String get collectionActionEdit => 'ערוך פרטים';

  @override
  String get collectionFabOpenActions => 'פתח אפשרויות הוספה';

  @override
  String get collectionFilterAll => 'הכל';

  @override
  String get collectionOfflineMode => 'מצב לא מקוון';

  @override
  String get collectionSearchHint => 'חיפוש';

  @override
  String get collectionSortTooltip => 'מיון';

  @override
  String get commonCancel => 'ביטול';

  @override
  String get commonDownloadFailedRetry =>
      'ההורדה נכשלה. הקישו הקשה כפולה כדי לנסות שוב.';

  @override
  String get commonError => 'שגיאה';

  @override
  String get commonGotIt => 'הבנתי';

  @override
  String get commonLoading => 'טוען...';

  @override
  String get commonRetry => 'נסה שוב';

  @override
  String get commonUnknown => 'לא ידוע';

  @override
  String get guidanceNextStep => 'הבא';

  @override
  String get guidancePreviousStep => 'חזרה';

  @override
  String get guidanceSkip => 'דלג';

  @override
  String get helpFaq => 'שאלות נפוצות';

  @override
  String get helpFaqNoResults => 'לא נמצאו שאלות תואמות.';

  @override
  String get helpFaqSearchHint => 'חיפוש שאלות...';

  @override
  String get helpTitle => 'עזרה';

  @override
  String get monetizationPaywallError => 'משהו השתבש. אנא נסה שוב.';

  @override
  String get monetizationPaywallPurchaseButton => 'פתחו';

  @override
  String get monetizationPaywallRestoreButton => 'שחזור רכישה';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'ברוכים השבים. הכול פתוח שוב.';

  @override
  String get monetizationPaywallStoreRetry => 'לנסות שוב';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'לא ניתן לטעון את אפשרויות הרכישה. אנא נסה שוב.';

  @override
  String get monetizationPaywallSubscribeButton => 'רכישת מנוי';

  @override
  String get monetizationPaywallSubtitle => 'רכישה אחת, שלכם לתמיד';

  @override
  String get monetizationPaywallTitle => 'פתחו הכול';

  @override
  String get monetizationRestoreNotFoundToast => 'לא נמצאה רכישה';

  @override
  String get monetizationRestorePurchasesAction => 'שחזר רכישות';

  @override
  String get monetizationRestoreSuccessToast => 'הרכישה שוחזרה';

  @override
  String get monetizationSectionTitle => 'פרימיום';

  @override
  String get monetizationStatusFree => 'חינמי';

  @override
  String get monetizationStatusLabel => 'סטטוס';

  @override
  String get monetizationStatusUnlocked => 'פתוח';

  @override
  String get monetizationUnlockNudgeBody => 'פתחו הכול ברכישה חד-פעמית.';

  @override
  String get monetizationUnlockNudgeCta => 'פתחו';

  @override
  String get monetizationUnlockNudgeDismiss => 'לא עכשיו';

  @override
  String get monetizationUnlockNudgeTitle => 'נהנית?';

  @override
  String get viewerCloseTooltip => 'סגור';

  @override
  String get viewerContentsTooltip => 'תוכן';

  @override
  String get viewerNextSectionTooltip => 'המקטע הבא';

  @override
  String get viewerNextUnitTooltip => 'עמוד הבא';

  @override
  String get viewerPreviousSectionTooltip => 'מקטע קודם';

  @override
  String get viewerPreviousUnitTooltip => 'עמוד קודם';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'הגדרות';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'עמוד $current מתוך $total';
  }
}
