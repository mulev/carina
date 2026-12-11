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
  String get catalogAddSourceAction => 'Ekle';

  @override
  String get catalogAddSourceHint => 'Adres';

  @override
  String get catalogAddSourceTitle => 'Katalog Ekle';

  @override
  String get catalogAddSourceUnreachable => 'Bu adres yanıt vermedi.';

  @override
  String get catalogAxisAuthor => 'Yazar';

  @override
  String get catalogAxisLanguage => 'Dil';

  @override
  String get catalogAxisSubject => 'Konu';

  @override
  String get catalogBackToFrontPage => 'Ön sayfaya dön';

  @override
  String get catalogCancelSearch => 'Aramayı iptal et';

  @override
  String get catalogClearSearch => 'Aramayı Temizle';

  @override
  String get catalogDropKind => 'Türü kaldır';

  @override
  String get catalogDropLanguage => 'Dili kaldır';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source içinde $kind var, $language dilinde öğelar da var. Ama ikisi birden olan yok.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return '$language dilinde $kind yok';
  }

  @override
  String get catalogErrorNetwork =>
      'Bağlantınızı kontrol edin ve tekrar deneyin.';

  @override
  String catalogFailBusy(String source) {
    return '$source şu anda meşgul.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source artık şunu sunmuyor: $what';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source şunu açmadı: $what';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source bu uygulamanın henüz veremediği bir oturum açma istiyor.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host bu uygulamanın okuyamadığı bir yanıt verdi.';
  }

  @override
  String get catalogFrontPage => 'ön sayfa';

  @override
  String get catalogGroupEverythingElse => 'Diğerleri';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu ekranda $count öğe. Gruplama: $axis',
      one: 'Bu ekranda $count öğe. Gruplama: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb boş.';
  }

  @override
  String get catalogMoreFromSource => 'Bu katalogdan daha fazlası';

  @override
  String get catalogMoreInformation => 'Daha fazla bilgi';

  @override
  String get catalogNothingToAcquire => 'Kullanılabilir indirme formatı yok';

  @override
  String catalogNothingToShow(String source) {
    return '$source gösterilecek bir şey yayımlamadı.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source bunu yalnızca $format biçiminde yayımlamış; bu uygulama o biçimi açamıyor.';
  }

  @override
  String get catalogOtherFormats => 'Diğer biçimler';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Bu uygulama yalnızca bu ekrandaki öğeleri daraltır. Katalogun geri kalanı değişmez.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return 'Bunu $source kendisi yanıtlıyor, bu yüzden katalogun tamamı daraltılır.';
  }

  @override
  String get catalogPillAnyKind => 'Her şey';

  @override
  String get catalogPillAnyLanguage => 'Tüm diller';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tür · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Dil · $language';
  }

  @override
  String get catalogRemoveSource => 'Kaldır';

  @override
  String catalogResultsFor(String query) {
    return '“$query” için sonuçlar';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · bugün yanıt vermiyor';
  }

  @override
  String get catalogSearchHint => 'Bu katalogda ara';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$source içinde “$query” ile eşleşen bir şey yok.';
  }

  @override
  String get catalogSearchTooltip => 'Ara';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source zaten listenizde var';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'bu ekranda $total ögeden $n tanesi',
      one: 'bu ekranda $total ögeden $n tanesi',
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
      'wayIn': '$source kataloğundaki $language öğelar, $wayIn',
      'crumb': '$crumb · kataloğa göre yalnızca $language',
      'search': '$source, $kind içinde “$query” aradı',
      'other': 'Tek dil, tek dosya türü: bunu kataloğun kendisi söylüyor.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · kataloğun kendi sıralaması';
  }

  @override
  String get catalogSwitcherTitle => 'Kataloglar';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source ana sayfası';
  }

  @override
  String get catalogTryAgain => 'Yeniden dene';

  @override
  String catalogVisitWebsite(String source) {
    return '$source sitesine git';
  }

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
  String get commonCancel => 'İptal';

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

  @override
  String get guidanceNextStep => 'İleri';

  @override
  String get guidancePreviousStep => 'Geri';

  @override
  String get guidanceSkip => 'Atla';

  @override
  String get helpFaq => 'Sık sorulan sorular';

  @override
  String get helpFaqNoResults => 'Eşleşen soru bulunamadı.';

  @override
  String get helpFaqSearchHint => 'Soru ara...';

  @override
  String get helpTitle => 'Yardım';

  @override
  String get monetizationPaywallError =>
      'Bir şeyler ters gitti. Lütfen tekrar deneyin.';

  @override
  String get monetizationPaywallPurchaseButton => 'Kilidi aç';

  @override
  String get monetizationPaywallRestoreButton => 'Satın almayı geri yükle';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Tekrar hoş geldin. Her şey yeniden açıldı.';

  @override
  String get monetizationPaywallStoreRetry => 'Yeniden dene';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Satın alma seçenekleri yüklenemedi. Lütfen tekrar deneyin.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abone ol';

  @override
  String get monetizationPaywallSubtitle =>
      'Tek seferlik alım, sonsuza dek senin';

  @override
  String get monetizationPaywallTitle => 'Her şeyin kilidini aç';

  @override
  String get monetizationRestoreNotFoundToast => 'Satın alma bulunamadı';

  @override
  String get monetizationRestorePurchasesAction => 'Satın almaları geri yükle';

  @override
  String get monetizationRestoreSuccessToast => 'Satın alma geri yüklendi';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Ücretsiz';

  @override
  String get monetizationStatusLabel => 'Durum';

  @override
  String get monetizationStatusUnlocked => 'Kilidi açıldı';

  @override
  String get monetizationUnlockNudgeBody =>
      'Tek seferlik satın almayla her şeyin kilidini aç.';

  @override
  String get monetizationUnlockNudgeCta => 'Kilidi aç';

  @override
  String get monetizationUnlockNudgeDismiss => 'Şimdi değil';

  @override
  String get monetizationUnlockNudgeTitle => 'Beğendiniz mi?';

  @override
  String get viewerCloseTooltip => 'Kapat';

  @override
  String get viewerContentsTooltip => 'İçindekiler';

  @override
  String get viewerNextSectionTooltip => 'Sonraki bölüm';

  @override
  String get viewerNextUnitTooltip => 'Sonraki sayfa';

  @override
  String get viewerPreviousSectionTooltip => 'Önceki bölüm';

  @override
  String get viewerPreviousUnitTooltip => 'Önceki sayfa';

  @override
  String viewerProgressPercent(int percent) {
    return '%$percent';
  }

  @override
  String get viewerSettingsTooltip => 'Ayarlar';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$total sayfadan $current. sayfa';
  }
}
