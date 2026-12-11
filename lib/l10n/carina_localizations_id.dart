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
  String get catalogAddSourceAction => 'Tambah';

  @override
  String get catalogAddSourceHint => 'Alamat';

  @override
  String get catalogAddSourceTitle => 'Tambah katalog';

  @override
  String get catalogAddSourceUnreachable => 'Alamat itu tidak menjawab.';

  @override
  String get catalogAxisAuthor => 'Penulis';

  @override
  String get catalogAxisLanguage => 'Bahasa';

  @override
  String get catalogAxisSubject => 'Subjek';

  @override
  String get catalogBackToFrontPage => 'Kembali ke halaman depan';

  @override
  String get catalogCancelSearch => 'Batalkan pencarian';

  @override
  String get catalogClearSearch => 'Hapus pencarian';

  @override
  String get catalogDropKind => 'Hapus jenis';

  @override
  String get catalogDropLanguage => 'Hapus bahasa';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source punya $kind, dan punya item dalam bahasa $language. Tapi tidak ada yang keduanya sekaligus.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Tidak ada $kind dalam bahasa $language';
  }

  @override
  String get catalogErrorNetwork => 'Periksa koneksi Anda dan coba lagi.';

  @override
  String catalogFailBusy(String source) {
    return '$source sedang sibuk.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source tidak lagi memiliki $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source tidak membuka $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source meminta masuk yang belum bisa diberikan aplikasi ini.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host menjawab dengan sesuatu yang tidak bisa dibaca aplikasi ini.';
  }

  @override
  String get catalogFrontPage => 'halaman depan';

  @override
  String get catalogGroupEverythingElse => 'Selebihnya';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item di layar ini, menurut $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb kosong.';
  }

  @override
  String get catalogMoreFromSource => 'Lainnya dari katalog ini';

  @override
  String get catalogMoreInformation => 'Informasi lainnya';

  @override
  String get catalogNothingToAcquire => 'Tidak ada format unduhan tersedia';

  @override
  String catalogNothingToShow(String source) {
    return '$source tidak menerbitkan apa pun untuk ditampilkan.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source hanya menerbitkan ini dalam format $format, yang tidak bisa dibuka aplikasi ini.';
  }

  @override
  String get catalogOtherFormats => 'Format lain';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Aplikasi ini mempersempit item di layar ini saja. Sisa katalog tidak berubah.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source menjawabnya sendiri, jadi seluruh katalog ikut dipersempit.';
  }

  @override
  String get catalogPillAnyKind => 'Apa saja';

  @override
  String get catalogPillAnyLanguage => 'Semua bahasa';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Jenis · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Bahasa · $language';
  }

  @override
  String get catalogRemoveSource => 'Hapus';

  @override
  String catalogResultsFor(String query) {
    return 'Hasil untuk “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · tidak merespons hari ini';
  }

  @override
  String get catalogSearchHint => 'Cari di katalog ini';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Tidak ada di $source yang cocok dengan “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Cari';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source sudah ada di daftar Anda';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n dari $total di layar ini',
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
      'wayIn': 'item berbahasa $language dari $source di $wayIn',
      'crumb': '$crumb · hanya berbahasa $language, menurut katalog',
      'search': '$source mencari “$query” di $kind miliknya',
      'other':
          'Satu bahasa, satu jenis berkas: katalognya sendiri yang mengatakannya.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · urutan katalog itu sendiri';
  }

  @override
  String get catalogSwitcherTitle => 'Katalog';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Halaman depan $source';
  }

  @override
  String get catalogTryAgain => 'Coba lagi';

  @override
  String catalogVisitWebsite(String source) {
    return 'Kunjungi $source';
  }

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
  String get commonCancel => 'Batal';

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

  @override
  String get guidanceNextStep => 'Berikutnya';

  @override
  String get guidancePreviousStep => 'Kembali';

  @override
  String get guidanceSkip => 'Lewati';

  @override
  String get helpFaq => 'Pertanyaan umum';

  @override
  String get helpFaqNoResults => 'Tidak ditemukan pertanyaan yang cocok.';

  @override
  String get helpFaqSearchHint => 'Cari pertanyaan...';

  @override
  String get helpTitle => 'Bantuan';

  @override
  String get monetizationPaywallError => 'Ada yang salah. Silakan coba lagi.';

  @override
  String get monetizationPaywallPurchaseButton => 'Buka kunci';

  @override
  String get monetizationPaywallRestoreButton => 'Pulihkan pembelian';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Selamat datang kembali. Semua terbuka lagi.';

  @override
  String get monetizationPaywallStoreRetry => 'Coba lagi';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Opsi pembelian tidak dapat dimuat. Silakan coba lagi.';

  @override
  String get monetizationPaywallSubscribeButton => 'Berlangganan';

  @override
  String get monetizationPaywallSubtitle => 'Sekali beli, milikmu selamanya';

  @override
  String get monetizationPaywallTitle => 'Buka semua';

  @override
  String get monetizationRestoreNotFoundToast =>
      'Tidak ada pembelian ditemukan';

  @override
  String get monetizationRestorePurchasesAction => 'Pulihkan pembelian';

  @override
  String get monetizationRestoreSuccessToast => 'Pembelian dipulihkan';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratis';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Terbuka';

  @override
  String get monetizationUnlockNudgeBody =>
      'Buka semua dengan pembelian sekali waktu.';

  @override
  String get monetizationUnlockNudgeCta => 'Buka kunci';

  @override
  String get monetizationUnlockNudgeDismiss => 'Bukan sekarang';

  @override
  String get monetizationUnlockNudgeTitle => 'Menikmatinya?';

  @override
  String get viewerCloseTooltip => 'Tutup';

  @override
  String get viewerContentsTooltip => 'Daftar isi';

  @override
  String get viewerNextSectionTooltip => 'Bagian berikutnya';

  @override
  String get viewerNextUnitTooltip => 'Halaman berikutnya';

  @override
  String get viewerPreviousSectionTooltip => 'Bagian sebelumnya';

  @override
  String get viewerPreviousUnitTooltip => 'Halaman sebelumnya';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Pengaturan';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Halaman $current dari $total';
  }
}
