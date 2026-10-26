// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class CarinaLocalizationsTr extends CarinaLocalizations {
  CarinaLocalizationsTr([String locale = 'tr']) : super(locale);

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
