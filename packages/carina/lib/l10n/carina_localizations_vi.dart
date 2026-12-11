// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class CarinaLocalizationsVi extends CarinaLocalizations {
  CarinaLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Thêm dù sao';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Mở \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Mục này trùng với một mục đã có trong bộ sưu tập của bạn.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Mục này đã có trong bộ sưu tập của bạn.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Mục này có thể đã có trong bộ sưu tập của bạn.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Đã có trong bộ sưu tập của bạn';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Nền tảng không được hỗ trợ';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Vui lòng bật quyền lưu trữ trong cài đặt';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Cần quyền lưu trữ để thêm mục';

  @override
  String get bootstrapErrorSurfaceMessage => 'Đã xảy ra lỗi. Vui lòng thử lại.';

  @override
  String get catalogAddSourceAction => 'Thêm';

  @override
  String get catalogAddSourceHint => 'Địa chỉ';

  @override
  String get catalogAddSourceTitle => 'Thêm danh mục';

  @override
  String get catalogAddSourceUnreachable => 'Địa chỉ đó không phản hồi.';

  @override
  String get catalogAxisAuthor => 'Tác giả';

  @override
  String get catalogAxisLanguage => 'Ngôn ngữ';

  @override
  String get catalogAxisSubject => 'Chủ đề';

  @override
  String get catalogBackToFrontPage => 'Về trang đầu';

  @override
  String get catalogCancelSearch => 'Hủy tìm kiếm';

  @override
  String get catalogClearSearch => 'Xóa tìm kiếm';

  @override
  String get catalogDropKind => 'Bỏ loại';

  @override
  String get catalogDropLanguage => 'Bỏ ngôn ngữ';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source có $kind và có mục bằng tiếng $language. Nhưng không có cuốn nào vừa là cả hai.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Không có $kind bằng tiếng $language';
  }

  @override
  String get catalogErrorNetwork => 'Kiểm tra kết nối và thử lại.';

  @override
  String catalogFailBusy(String source) {
    return '$source đang bận.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source không còn $what nữa.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source đã không mở $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source yêu cầu đăng nhập mà ứng dụng này chưa thể cung cấp.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host trả lời bằng thứ gì đó ứng dụng này không đọc được.';
  }

  @override
  String get catalogFrontPage => 'trang đầu';

  @override
  String get catalogGroupEverythingElse => 'Tất cả phần còn lại';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mục trên màn hình này, theo $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Không có gì trong $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Thêm từ danh mục này';

  @override
  String get catalogMoreInformation => 'Thông tin thêm';

  @override
  String get catalogNothingToAcquire => 'Không có định dạng tải xuống nào';

  @override
  String catalogNothingToShow(String source) {
    return '$source chưa xuất bản gì để hiển thị.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source chỉ phát hành mục này ở định dạng $format, mà ứng dụng này không mở được.';
  }

  @override
  String get catalogOtherFormats => 'Định dạng khác';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ứng dụng này chỉ lọc mục trên màn hình này. Phần còn lại của danh mục không đổi.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source tự trả lời câu này, nên cả danh mục đều được lọc.';
  }

  @override
  String get catalogPillAnyKind => 'Mọi thứ';

  @override
  String get catalogPillAnyLanguage => 'Mọi ngôn ngữ';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Loại · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Ngôn ngữ · $language';
  }

  @override
  String get catalogRemoveSource => 'Xóa';

  @override
  String catalogResultsFor(String query) {
    return 'Kết quả cho “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · hôm nay không phản hồi';
  }

  @override
  String get catalogSearchHint => 'Tìm trong danh mục này';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Không có gì trong $source khớp với “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Tìm kiếm';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source đã có trong danh sách của bạn';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n trên $total ở màn hình này',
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
      'wayIn': 'mục tiếng $language từ $source trong $wayIn',
      'crumb': '$crumb · chỉ tiếng $language, theo danh mục',
      'search': '$source đã tìm “$query” trong $kind của mình',
      'other': 'Một ngôn ngữ, một loại tệp: chính danh mục nói vậy.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · thứ tự của chính danh mục';
  }

  @override
  String get catalogSwitcherTitle => 'Danh mục';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Trang đầu của $source';
  }

  @override
  String get catalogTryAgain => 'Thử lại';

  @override
  String catalogVisitWebsite(String source) {
    return 'Truy cập $source';
  }

  @override
  String get collectionActionEdit => 'Chỉnh sửa chi tiết';

  @override
  String get collectionFabOpenActions => 'Mở tùy chọn thêm';

  @override
  String get collectionFilterAll => 'Tất cả';

  @override
  String get collectionOfflineMode => 'Chế độ ngoại tuyến';

  @override
  String get collectionSearchHint => 'Tìm kiếm';

  @override
  String get collectionSortTooltip => 'Sắp xếp';

  @override
  String get commonCancel => 'Hủy';

  @override
  String get commonDownloadFailedRetry =>
      'Tải xuống không thành công. Nhấn đúp để thử lại.';

  @override
  String get commonError => 'Lỗi';

  @override
  String get commonGotIt => 'Đã hiểu';

  @override
  String get commonLoading => 'Đang tải...';

  @override
  String get commonRetry => 'Thử lại';

  @override
  String get commonUnknown => 'Không rõ';

  @override
  String get guidanceNextStep => 'Tiếp';

  @override
  String get guidancePreviousStep => 'Quay lại';

  @override
  String get guidanceSkip => 'Bỏ qua';

  @override
  String get helpFaq => 'Câu hỏi thường gặp';

  @override
  String get helpFaqNoResults => 'Không tìm thấy câu hỏi phù hợp.';

  @override
  String get helpFaqSearchHint => 'Tìm câu hỏi...';

  @override
  String get helpTitle => 'Trợ giúp';

  @override
  String get monetizationPaywallError => 'Đã xảy ra lỗi. Vui lòng thử lại.';

  @override
  String get monetizationPaywallPurchaseButton => 'Mở khóa';

  @override
  String get monetizationPaywallRestoreButton => 'Khôi phục giao dịch mua';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Chào mừng trở lại. Mọi thứ đã được mở khóa lại.';

  @override
  String get monetizationPaywallStoreRetry => 'Thử lại';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Không thể tải tùy chọn mua hàng. Vui lòng thử lại.';

  @override
  String get monetizationPaywallSubscribeButton => 'Đăng ký';

  @override
  String get monetizationPaywallSubtitle => 'Mua một lần, của bạn mãi mãi';

  @override
  String get monetizationPaywallTitle => 'Mở khóa mọi thứ';

  @override
  String get monetizationRestoreNotFoundToast => 'Không tìm thấy giao dịch';

  @override
  String get monetizationRestorePurchasesAction => 'Khôi phục giao dịch';

  @override
  String get monetizationRestoreSuccessToast => 'Đã khôi phục giao dịch';

  @override
  String get monetizationSectionTitle => 'Cao cấp';

  @override
  String get monetizationStatusFree => 'Miễn phí';

  @override
  String get monetizationStatusLabel => 'Trạng thái';

  @override
  String get monetizationStatusUnlocked => 'Đã mở khóa';

  @override
  String get monetizationUnlockNudgeBody => 'Mở khóa mọi thứ với một lần mua.';

  @override
  String get monetizationUnlockNudgeCta => 'Mở khóa';

  @override
  String get monetizationUnlockNudgeDismiss => 'Không phải bây giờ';

  @override
  String get monetizationUnlockNudgeTitle => 'Bạn có thích không?';

  @override
  String get viewerCloseTooltip => 'Đóng';

  @override
  String get viewerContentsTooltip => 'Mục lục';

  @override
  String get viewerNextSectionTooltip => 'Phần tiếp theo';

  @override
  String get viewerNextUnitTooltip => 'Trang tiếp theo';

  @override
  String get viewerPreviousSectionTooltip => 'Phần trước';

  @override
  String get viewerPreviousUnitTooltip => 'Trang trước';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Cài đặt';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Trang $current trên $total';
  }
}
