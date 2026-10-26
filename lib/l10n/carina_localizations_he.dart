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
}
