// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class CarinaLocalizationsUr extends CarinaLocalizations {
  CarinaLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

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
}
