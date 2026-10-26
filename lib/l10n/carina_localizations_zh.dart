// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class CarinaLocalizationsZh extends CarinaLocalizations {
  CarinaLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => '仍然添加';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '打开《$title》';
  }

  @override
  String get acquisitionDuplicateSheetBody => '此项目与您收藏中已有的一项相同。';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence => '此项目已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence => '此项目可能已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetTitle => '已在您的收藏中';

  @override
  String get acquisitionPermissionPlatformNotSupported => '平台不受支持';

  @override
  String get acquisitionPermissionStorageEnableInSettings => '请在设置中启用存储权限';

  @override
  String get acquisitionPermissionStorageRequired => '添加项目需要存储权限';

  @override
  String get bootstrapErrorSurfaceMessage => '出现了问题，请重试。';

  @override
  String get collectionActionEdit => '编辑详情';

  @override
  String get collectionFabOpenActions => '打开添加选项';

  @override
  String get collectionFilterAll => '全部';

  @override
  String get collectionOfflineMode => '离线模式';

  @override
  String get collectionSearchHint => '搜索';

  @override
  String get collectionSortTooltip => '排序';

  @override
  String get commonDownloadFailedRetry => '下载失败。双击以重试。';

  @override
  String get commonError => '错误';

  @override
  String get commonGotIt => '知道了';

  @override
  String get commonLoading => '加载中...';

  @override
  String get commonRetry => '重试';

  @override
  String get commonUnknown => '未知';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class CarinaLocalizationsZhTw extends CarinaLocalizationsZh {
  CarinaLocalizationsZhTw() : super('zh_TW');

  @override
  String get acquisitionDuplicateAddAnyway => '仍然新增';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '開啟《$title》';
  }

  @override
  String get acquisitionDuplicateSheetBody => '此項目與您收藏中已有的一項相同。';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence => '此項目已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence => '此項目可能已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetTitle => '已在您的收藏中';

  @override
  String get acquisitionPermissionPlatformNotSupported => '不支援此平台';

  @override
  String get acquisitionPermissionStorageEnableInSettings => '請在設定中啟用儲存空間權限';

  @override
  String get acquisitionPermissionStorageRequired => '新增項目需要儲存空間權限';

  @override
  String get bootstrapErrorSurfaceMessage => '發生了問題，請重試。';

  @override
  String get collectionActionEdit => '編輯詳情';

  @override
  String get collectionFabOpenActions => '開啟新增選項';

  @override
  String get collectionFilterAll => '全部';

  @override
  String get collectionOfflineMode => '離線模式';

  @override
  String get collectionSearchHint => '搜尋';

  @override
  String get collectionSortTooltip => '排序';

  @override
  String get commonDownloadFailedRetry => '下載失敗。點兩下以重試。';

  @override
  String get commonError => '錯誤';

  @override
  String get commonGotIt => '知道了';

  @override
  String get commonLoading => '載入中...';

  @override
  String get commonRetry => '重試';

  @override
  String get commonUnknown => '未知';
}
