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
}
