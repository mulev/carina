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
}
