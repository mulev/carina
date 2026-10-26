// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class CarinaLocalizationsId extends CarinaLocalizations {
  CarinaLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Tambahkan saja';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Buka \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Item ini cocok dengan satu yang sudah ada di koleksi Anda.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Item ini sudah ada di koleksi Anda.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Item ini mungkin sudah ada di koleksi Anda.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Sudah ada di koleksi Anda';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platform tidak didukung';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Harap aktifkan izin penyimpanan di pengaturan';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Izin penyimpanan diperlukan untuk menambahkan item';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Ada yang salah. Silakan coba lagi.';

  @override
  String get collectionActionEdit => 'Edit Detail';

  @override
  String get collectionFabOpenActions => 'Buka opsi tambah';

  @override
  String get collectionFilterAll => 'Semua';

  @override
  String get collectionOfflineMode => 'Mode offline';

  @override
  String get collectionSearchHint => 'Cari';

  @override
  String get collectionSortTooltip => 'Urutkan';

  @override
  String get commonDownloadFailedRetry =>
      'Pengunduhan gagal. Ketuk dua kali untuk mencoba lagi.';

  @override
  String get commonError => 'Kesalahan';

  @override
  String get commonGotIt => 'Mengerti';

  @override
  String get commonLoading => 'Memuat...';

  @override
  String get commonRetry => 'Coba lagi';

  @override
  String get commonUnknown => 'Tidak diketahui';
}
