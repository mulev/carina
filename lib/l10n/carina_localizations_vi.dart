// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class CarinaLocalizationsVi extends CarinaLocalizations {
  CarinaLocalizationsVi([String locale = 'vi']) : super(locale);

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
