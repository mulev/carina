// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class CarinaLocalizationsId extends CarinaLocalizations {
  CarinaLocalizationsId([String locale = 'id']) : super(locale);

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
