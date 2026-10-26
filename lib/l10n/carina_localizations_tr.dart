// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class CarinaLocalizationsTr extends CarinaLocalizations {
  CarinaLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Yine de ekle';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '\"$title\" kitabını aç';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Bu öğe, koleksiyonunuzda zaten bulunan bir öğeyle eşleşiyor.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Bu öğe zaten koleksiyonunuzda mevcut.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Bu öğe zaten koleksiyonunuzda mevcut olabilir.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Zaten koleksiyonunuzda var';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platform desteklenmiyor';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Lütfen ayarlarda depolama iznini etkinleştirin';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Öğe eklemek için depolama izni gereklidir';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Bir şeyler ters gitti. Lütfen tekrar deneyin.';

  @override
  String get collectionActionEdit => 'Ayrıntıları düzenle';

  @override
  String get collectionFabOpenActions => 'Ekleme seçeneklerini aç';

  @override
  String get collectionFilterAll => 'Tümü';

  @override
  String get collectionOfflineMode => 'Çevrimdışı mod';

  @override
  String get collectionSearchHint => 'Ara';

  @override
  String get collectionSortTooltip => 'Sırala';

  @override
  String get commonDownloadFailedRetry =>
      'İndirme başarısız oldu. Yeniden denemek için iki kez dokunun.';

  @override
  String get commonError => 'Hata';

  @override
  String get commonGotIt => 'Anladım';

  @override
  String get commonLoading => 'Yükleniyor...';

  @override
  String get commonRetry => 'Tekrar Dene';

  @override
  String get commonUnknown => 'Bilinmiyor';
}
